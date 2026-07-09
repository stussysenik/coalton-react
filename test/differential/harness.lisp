;;;; Differential test harness v0.
;;;;
;;;; The load-bearing artifact of proposal 0001 (axiom 11, "portable-subset
;;;; discipline"). For a portable program it runs the SAME source two ways and
;;;; asserts the results are identical:
;;;;
;;;;   SBCL  : Coalton compiles + runs the program natively; we call the function.
;;;;   V8    : vellum emits the program to an ES module; Node runs it.
;;;;
;;;; A case passes iff the two normalised results are string-equal. The suite
;;;; exits 0 iff every case passes. This file is written to outlive the spike:
;;;; adding a case is data, not code.

(defpackage #:vellum/differential
  (:use #:cl)
  (:local-nicknames
   (#:emit  #:vellum/emit)
   (#:entry #:coalton-impl/entry)
   (#:source #:coalton-impl/source))
  (:export #:run-suite))
(in-package #:vellum/differential)

;;; --- A differential case ---------------------------------------------------

(defstruct dcase
  "One differential test.
  SOURCE   : a Coalton program (portable subset).
  PACKAGE  : the Coalton package the program defines (for the SBCL call).
  FN       : symbol-name of the function to exercise.
  CL-ARGS  : arguments for the SBCL-side call, applied left-to-right (curried).
  JS-CALL  : the JavaScript expression exercising the emitted module."
  (label   "" :type string)
  (source  "" :type string)
  (package "" :type string)
  (fn      "" :type string)
  (cl-args nil :type list)
  (js-call "" :type string))

(defun normalize (x)
  "Canonical string form for cross-runtime comparison."
  (string-trim '(#\Space #\Tab #\Newline #\Return) (princ-to-string x)))

;;; --- The two runtimes ------------------------------------------------------

(defun run-sbcl (case)
  "Compile + load CASE's Coalton source on SBCL, call the function, return the
normalised result string."
  (entry:compile (source:make-source-string (dcase-source case) :name (dcase-label case))
                 :load t)
  (let ((fn (find-symbol (dcase-fn case) (dcase-package case))))
    (unless (and fn (fboundp fn))
      (error "SBCL: function ~a not found in package ~a"
             (dcase-fn case) (dcase-package case)))
    ;; Left fold = Coalton's curried calling convention. Unary (one arg) and
    ;; curried (n args) cases are then expressed identically.
    (normalize (reduce (lambda (f a) (funcall f a))
                       (dcase-cl-args case) :initial-value fn))))

(defun run-v8 (case)
  "Emit CASE's Coalton source to an ES module, run JS-CALL in Node, return the
normalised stdout."
  (let* ((mjs (merge-pathnames "dist/hello.mjs"))
         (runner (merge-pathnames "dist/_diff-runner.mjs")))
    (emit:emit-module-to-file (dcase-source case) mjs)
    (with-open-file (out runner :direction :output :if-exists :supersede
                                :if-does-not-exist :create)
      (format out "import * as M from './hello.mjs';~%~
                   process.stdout.write(String(~a));~%" (dcase-js-call case)))
    (normalize
     (uiop:run-program (list "node" (namestring runner))
                       :output '(:string :stripped t)))))

;;; --- Mangling injectivity (0001 review finding, repaid by 0002) ------------
;;; Distinct Coalton identifiers must never mangle to the same JS name. We prove
;;; it on a battery of adversarial pairs that the old (collapse-to-`_`) scheme
;;; failed. Data, not code: extend the list, not the logic.
;;;
;;; Domain note: `mangle` operates on Coalton SYMBOL-NAMES, which the reader
;;; case-normalises (upcases) before interning -- so no two distinct source
;;; symbols differ only in case, and downcasing inside `mangle` stays injective.
;;; The battery is therefore drawn from that domain (upcased identifiers); the
;;; real historical collision was `-` vs `_`, both uppercase.

(defparameter *mangle-adversarial*
  '("X-1" "X_1" "A-B" "A_B" "A--B" "A__B"
    "+" "-" "*" "/" "A/B" "A B" "A:B"
    "INSTANCE/CLS:NUM INTEGER" "INSTANCE/CLS:EQ INTEGER"
    "CLASS/NUM" "CLASS-NUM" "$" "$5F$" "_" "__")
  "Identifiers chosen to collide under a naive downcase+underscore mangler.")

(defun check-mangle-injectivity ()
  "Return T iff every identifier in *mangle-adversarial* mangles to a unique,
non-empty string. Prints a report."
  (let ((seen (make-hash-table :test 'equal))
        (ok t))
    (format t "~&mangling injectivity~%--------------------~%")
    (dolist (id *mangle-adversarial*)
      (let ((m (vellum/emit::mangle id)))
        (when (or (string= m "") (gethash m seen))
          (setf ok nil)
          (format t "~&[FAIL] ~s -> ~s (collides with ~s)~%"
                  id m (gethash m seen)))
        (setf (gethash m seen) id)))
    (format t "~&~a: ~a identifiers, ~a distinct mangles~%"
            (if ok "PASS" "FAIL")
            (length *mangle-adversarial*) (hash-table-count seen))
    ok))

;;; --- The suite -------------------------------------------------------------

;;; 0002 sources -------------------------------------------------------------
;;; General application: one user function calling another. `comp` composes two
;;; monomorphic Integer functions -- the exact boundary 0001 could not cross.
(defparameter *compose-source*
  "(package vellum-compose
  (import coalton-prelude))
(declare add2 (Integer -> Integer))
(define (add2 x) (+ 2 x))
(declare sq (Integer -> Integer))
(define (sq x) (* x x))
(declare comp (Integer -> Integer))
(define (comp x) (sq (add2 x)))")

;;; A `let` body lowered to a self-invoking arrow with `const` bindings.
(defparameter *let-source*
  "(package vellum-let
  (import coalton-prelude))
(declare uselet (Integer -> Integer))
(define (uselet x) (let ((y (+ x 1))) (* y y)))")

;;; Dictionary passing: a user-defined class with TWO instances dispatched
;;; polymorphically. `go` is constrained (Doubler :a); `go-int` / `go-bool` use
;;; it at Integer / Boolean, so each passes a different runtime dictionary. The
;;; specializer cannot see through this -- dispatch is on a value, not a type.
(defparameter *dict-source*
  "(package vellum-dict
  (import coalton-prelude))
(define-class (Doubler :a)
  (dbl (:a -> Integer)))
(define-instance (Doubler Integer)
  (define (dbl n) (* 2 n)))
(define-instance (Doubler Boolean)
  (define (dbl b) 7))
(declare go (Doubler :a => :a -> Integer))
(define (go x) (+ (dbl x) 1))
(declare go-int (Integer -> Integer))
(define (go-int x) (go x))
(declare go-bool (Boolean -> Integer))
(define (go-bool b) (go b))")

;;; 0001's ORIGINAL target, finally compiled: the undeclared, polymorphic add2
;;; (Num :a => :a -> :a). Used at Integer, it passes the prelude's Num Integer
;;; dictionary -- which the emitter now materialises. A literal must route
;;; through fromInt (dynamic dict path). This is the gate item 0001 deferred.
(defparameter *poly-source*
  "(package vellum-poly
  (import coalton-prelude))
(define (add2 x) (+ 2 x))
(declare useadd2 (Integer -> Integer))
(define (useadd2 x) (add2 x))")

(defparameter *cases*
  (list
   (make-dcase
    :label "add2-integer"
    :source emit:*hello-source*
    :package "VELLUM-HELLO"
    :fn "ADD2"
    :cl-args (list 40)
    :js-call "M.add2(40n)")
   ;; 0002: general application (composition) and let.
   (make-dcase
    :label "composition"
    :source *compose-source*
    :package "VELLUM-COMPOSE"
    :fn "COMP"
    :cl-args (list 5)
    :js-call "M.comp(5n)")
   (make-dcase
    :label "let-body"
    :source *let-source*
    :package "VELLUM-LET"
    :fn "USELET"
    :cl-args (list 4)
    :js-call "M.uselet(4n)")
   ;; 0002: dictionary passing -- two instances, polymorphic dispatch.
   (make-dcase
    :label "dict-dispatch-integer"
    :source *dict-source*
    :package "VELLUM-DICT"
    :fn "GO-INT"
    :cl-args (list 5)
    :js-call "M.go_int(5n)")
   (make-dcase
    :label "dict-dispatch-boolean"
    :source *dict-source*
    :package "VELLUM-DICT"
    :fn "GO-BOOL"
    :cl-args (list t)
    :js-call "M.go_bool(true)")
   ;; 0002: the undeclared polymorphic add2 (0001's original target) run at
   ;; Integer via the materialised Num Integer dictionary.
   (make-dcase
    :label "poly-add2-via-use"
    :source *poly-source*
    :package "VELLUM-POLY"
    :fn "USEADD2"
    :cl-args (list 40)
    :js-call "M.useadd2(40n)")
   ;; 0003: curried subtraction and multiplication over Num Integer. Curried
   ;; call on both sides -- cl-args folded, js-call literal.
   (make-dcase
    :label "sub-integer"
    :source emit:*showcase-source*
    :package "VELLUM-SHOWCASE"
    :fn "SUB"
    :cl-args (list 10 4)
    :js-call "M.sub(10n)(4n)")
   (make-dcase
    :label "mul-integer"
    :source emit:*showcase-source*
    :package "VELLUM-SHOWCASE"
    :fn "MUL"
    :cl-args (list 6 7)
    :js-call "M.mul(6n)(7n)"))
  "The differential suite. Growth is additive: a case is data, not code.")

(defun run-suite ()
  "Run every case. Print a report. Return T iff all pass."
  (let ((all-pass (check-mangle-injectivity)))
    (format t "~&~%vellum differential suite v0~%============================~%")
    (dolist (c *cases*)
      (let* ((sbcl (run-sbcl c))
             (v8   (run-v8 c))
             (pass (string= sbcl v8)))
        (setf all-pass (and all-pass pass))
        (format t "~&[~a] ~a~%     SBCL(Coalton) => ~s~%     V8(emitted)   => ~s~%"
                (if pass "PASS" "FAIL") (dcase-label c) sbcl v8)))
    (format t "~&----------------------------~%~a~%~%"
            (if all-pass "ALL PASS" "FAILURES PRESENT"))
    all-pass))
