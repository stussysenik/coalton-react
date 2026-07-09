;;;; Codegen AST -> JavaScript (ES module).
;;;;
;;;; Spike scope (proposal 0001): enough of the typed codegen AST to emit one
;;;; monomorphic Integer function as a clean, dependency-free ESM export. The
;;;; taste reference is PureScript's output: readable, no eval, no Lisp at
;;;; runtime.
;;;;
;;;; Anything outside the spike lane signals `unsupported' rather than emitting
;;;; wrong code -- a discovered corner is documented (design.md), never faked.

(in-package #:vellum/emit)

(define-condition unsupported (error)
  ((what :initarg :what :reader unsupported-what))
  (:report (lambda (c s)
             (format s "vellum spike does not yet emit: ~a~@
                        (deferred to a later proposal; see openspec/DEBT.md)"
                     (unsupported-what c)))))

(defun unsupported (fmt &rest args)
  (error 'unsupported :what (apply #'format nil fmt args)))

;;; --- Identifier mangling ---------------------------------------------------
;;; Coalton identifiers (e.g. X-1, COALTON/CLASSES:+, |INSTANCE/CLS:NUM INTEGER|)
;;; are not all valid JS identifiers. Mangling must be INJECTIVE: distinct Coalton
;;; symbols must never collide (0001 review finding: the old scheme mapped both `-`
;;; and `_` to `_`, so X-1 and X_1 collided). Scheme:
;;;
;;;   - letters      -> downcased  (bijective: Coalton's reader upcases every
;;;                                  symbol, so no two source symbols differ only
;;;                                  in case; keeps existing exports add2/sub/mul)
;;;   - [0-9_]       -> kept verbatim
;;;   - anything else-> "$" + lowercase-hex(char-code) + "$"  (and `$` itself is
;;;                     escaped, so `$` is a reserved sentinel that never appears raw)
;;;
;;; Decoding is unambiguous (scan; `$` opens a hex escape, everything else is a
;;; literal downcased-letter / digit / underscore), which is exactly injectivity.

(defun mangle (identifier)
  (declare (type (or symbol string) identifier))
  (let ((name (if (symbolp identifier) (symbol-name identifier) identifier)))
    (with-output-to-string (out)
      (loop :for ch :across name
            :do (cond
                  ((or (char<= #\A ch #\Z) (char<= #\a ch #\z))
                   (write-char (char-downcase ch) out))
                  ((or (digit-char-p ch) (char= ch #\_))
                   (write-char ch out))
                  (t (format out "$~(~x~)$" (char-code ch))))))))

;;; --- Primitive specializer -------------------------------------------------
;;; Coalton represents `(+ 2 x)` on Integer as the Num method `+` applied to a
;;; statically-resolved `Num Integer` dictionary plus operands:
;;;
;;;     (application COALTON/CLASSES:+
;;;                  (INSTANCE/CLS:NUM INTEGER)   ; resolved dict, a global
;;;                  <lhs> <rhs>)
;;;
;;; Rather than ship a dictionary runtime for primitives (out of scope here),
;;; we recognise the known primitive instance and emit a native JS operator --
;;; exactly what Coalton's own CL backend does via its specializer. General
;;; user-defined dictionary passing is deferred to proposal 0002.

(defun sym (name package)
  "Interned symbol NAME in PACKAGE, or NIL if the package/symbol is absent."
  (let ((pkg (find-package package)))
    (and pkg (find-symbol name pkg))))

(defun num-integer-instance-p (node)
  "True if NODE references the resolved `Num Integer' primitive instance."
  (and (ast:node-variable-p node)
       (eq (ast:node-variable-value node)
           (sym "INSTANCE/CLS:NUM INTEGER" "COALTON/MATH/NUM"))))

;;; Method symbol -> native JS infix operator, for recognised primitive instances.
;;; The three `Num' methods that map 1:1 onto a native BigInt operator. Integer
;;; division is intentionally absent: Coalton `Integer' division is not JS `/'
;;; (float / truncating BigInt), so it waits for its own reasoned lesson.
(defparameter *primitive-binops*
  (list (cons (sym "+" "COALTON/CLASSES") "+")
        (cons (sym "-" "COALTON/CLASSES") "-")
        (cons (sym "*" "COALTON/CLASSES") "*"))
  "Coalton Num-method symbol -> JS binary operator, on the `Num Integer' instance.")

(defun specialize-application (rator rands)
  "If (RATOR . RANDS) is a recognised primitive-instance method call, return its
native JS string; otherwise NIL."
  (when (ast:node-variable-p rator)
    (let ((op (cdr (assoc (ast:node-variable-value rator) *primitive-binops*))))
      (when (and op
                 (= 3 (length rands))
                 (num-integer-instance-p (first rands)))
        (format nil "(~a ~a ~a)"
                (emit-node (second rands)) op (emit-node (third rands)))))))

;;; --- Node walker -----------------------------------------------------------

(defun emit-literal (value)
  "Emit a literal. Coalton Integer is an arbitrary-precision integer -> BigInt."
  (typecase value
    (integer (format nil "~an" value))       ; Integer -> BigInt literal
    (t (unsupported "literal of type ~a" (type-of value)))))

(defun emit-node (node)
  "Emit NODE (a codegen-AST expression node) as a JavaScript expression string."
  (etypecase node
    (ast:node-literal
     (emit-literal (ast:node-literal-value node)))

    (ast:node-variable
     (mangle (ast:node-variable-value node)))

    (ast:node-abstraction
     (let ((params (mapcar #'mangle (ast:node-abstraction-vars node))))
       (format nil "(~{~a~^, ~}) => ~a"
               params (emit-node (ast:node-abstraction-subexpr node)))))

    (ast:node-application
     (let ((rator (ast:node-application-rator node))
           (rands (ast:node-application-rands node)))
       (or (specialize-application rator rands)
           (unsupported "general application / dictionary passing (rator ~a)"
                        (if (ast:node-variable-p rator)
                            (ast:node-variable-value rator)
                            (type-of rator))))))))

;;; --- Toplevel + module -----------------------------------------------------

(defun emit-toplevel (name node)
  "Emit a single toplevel binding NAME=NODE as an exported JS const."
  (declare (type symbol name))
  (unless (ast:node-abstraction-p node)
    (unsupported "non-function toplevel binding ~a" name))
  (format nil "export const ~a = ~a;" (mangle name) (emit-node node)))

(defparameter *module-header*
  "// Generated by vellum-emit (proposal 0001 spike). Do not edit by hand.~%~
   // Source: Coalton typed IR -> JavaScript. No runtime dependencies.~%")

(defun emit-module (source-string)
  "Compile SOURCE-STRING (a Coalton program) to a JavaScript ES-module string."
  (declare (type string source-string))
  (with-output-to-string (out)
    (format out *module-header*)
    (loop :for (name . node) :in (codegen-definitions source-string)
          :do (format out "~%~a~%" (emit-toplevel name node)))))
