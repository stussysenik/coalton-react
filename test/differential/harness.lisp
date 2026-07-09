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
  CL-ARGS  : arguments for the SBCL-side call (native Lisp values).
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
    (normalize (apply fn (dcase-cl-args case)))))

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

;;; --- The suite -------------------------------------------------------------

(defparameter *cases*
  (list
   (make-dcase
    :label "add2-integer"
    :source emit:*hello-source*
    :package "VELLUM-HELLO"
    :fn "ADD2"
    :cl-args (list 40)
    :js-call "M.add2(40n)"))
  "The differential suite. v0 has one case; growth is additive.")

(defun run-suite ()
  "Run every case. Print a report. Return T iff all pass."
  (let ((all-pass t))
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
