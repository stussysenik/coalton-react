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
;;;   - digits       -> kept verbatim
;;;   - `-`          -> `_`   (the common case: kebab-case + the renamer's numeric
;;;                            suffixes; readable, matches PureScript-ish taste)
;;;   - anything else-> "$" + lowercase-hex(char-code) + "$"   -- INCLUDING literal
;;;                     `_` (-> $5f$) so `_` is free to mean "was a dash", and `$`
;;;                     (-> $24$) so `$` is a reserved sentinel that never appears raw
;;;
;;; Decoding is unambiguous (scan: `_` was a dash, `$` opens a hex escape,
;;; everything else is a literal downcased-letter / digit), i.e. injective.

(defun mangle (identifier)
  (declare (type (or symbol string) identifier))
  (let ((name (if (symbolp identifier) (symbol-name identifier) identifier)))
    (with-output-to-string (out)
      (loop :for ch :across name
            :do (cond
                  ((or (char<= #\A ch #\Z) (char<= #\a ch #\z))
                   (write-char (char-downcase ch) out))
                  ((digit-char-p ch) (write-char ch out))
                  ((char= ch #\-) (write-char #\_ out))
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

;;; --- Builtin dictionaries (materialised on demand) -------------------------
;;; The prelude's `Num Integer` / `Eq Integer` instances live in Coalton's image,
;;; not in the user's translation unit -- so when a program passes one as a
;;; RUNTIME dictionary (dynamic dispatch on Integer, e.g. the undeclared
;;; polymorphic `(define (add2 x) (+ 2 x))` used at Integer), there is nothing to
;;; emit it from. We recognise the builtin symbols and materialise them: the Num
;;; method accessors on demand, and the `Num Integer` record (with its `Eq`
;;; superclass inlined) as a plain literal -- the specializer's static fast path
;;; is unchanged and still hides the instance whenever the dict is statically
;;; known. NOTE: these are hand-written templates keyed by symbol; deriving
;;; arbitrary prelude instances is future work (see openspec/DEBT.md).

(defvar *needed-builtins* nil
  "Set of builtin symbols referenced as runtime values in the current module.")

(defun num-method-symbols ()
  "The Num method symbols that may appear as runtime accessors."
  (remove nil (list (sym "+" "COALTON/CLASSES") (sym "-" "COALTON/CLASSES")
                    (sym "*" "COALTON/CLASSES") (sym "FROMINT" "COALTON/CLASSES"))))

(defun num-integer-dict-symbol ()
  "The prelude's resolved `Num Integer' instance dictionary global."
  (sym "INSTANCE/CLS:NUM INTEGER" "COALTON/MATH/NUM"))

(defun builtin-symbol-p (value)
  "True if VALUE is a builtin we can materialise (a Num method or Num Integer)."
  (or (member value (num-method-symbols) :test #'eq)
      (eq value (num-integer-dict-symbol))))

(defun num-integer-dict-js ()
  "The `Num Integer' dictionary as a plain record literal, Eq superclass inlined."
  (format nil "const ~a = { ~a: { ~a: (a) => (b) => (a === b) }, ~
               ~a: (a) => (b) => (a + b), ~a: (a) => (b) => (a - b), ~
               ~a: (a) => (b) => (a * b), ~a: (a) => a };~%"
          (mangle (num-integer-dict-symbol))
          (mangle "SUPER-0") (mangle (sym "==" "COALTON/CLASSES"))
          (mangle (sym "+" "COALTON/CLASSES")) (mangle (sym "-" "COALTON/CLASSES"))
          (mangle (sym "*" "COALTON/CLASSES")) (mangle (sym "FROMINT" "COALTON/CLASSES"))))

(defun emit-builtin-preamble ()
  "Emit definitions for every builtin noted in *needed-builtins* this module."
  (with-output-to-string (out)
    (dolist (s *needed-builtins*)
      (when (member s (num-method-symbols) :test #'eq)
        (format out "const ~a = (dict) => dict.~a;~%" (mangle s) (mangle s))))
    (when (member (num-integer-dict-symbol) *needed-builtins* :test #'eq)
      (write-string (num-integer-dict-js) out))))

;;; --- Node walker -----------------------------------------------------------

(defun emit-literal (value)
  "Emit a literal. Coalton Integer is an arbitrary-precision integer -> BigInt."
  (typecase value
    (integer (format nil "~an" value))       ; Integer -> BigInt literal
    (t (unsupported "literal of type ~a" (type-of value)))))

;;; Calling convention: uniformly curried. A Coalton abstraction of N variables
;;; emits N nested single-argument arrows `(a) => (b) => body`, so every
;;; application -- general (`node-application`) and saturated (`node-direct-
;;; application`) alike -- is applied one argument at a time: `f(a)(b)`. This is
;;; the PureScript shape and keeps the single rule for both node kinds.

(defun emit-curried-abstraction (vars body-string)
  "N nested single-arg arrows around BODY-STRING; `() => body` when VARS is empty."
  (if (null vars)
      (format nil "() => ~a" body-string)
      (format nil "~{(~a) => ~}~a" (mapcar #'mangle vars) body-string)))

(defun emit-callee (rator-string variable-p)
  "Parenthesize a callee unless it is a bare variable (readability)."
  (if variable-p rator-string (format nil "(~a)" rator-string)))

(defun emit-curried-call (callee-string rand-strings)
  "CALLEE applied to RAND-STRINGS one argument at a time: callee(a)(b)..."
  (format nil "~a~{(~a)~}" callee-string rand-strings))

(defun emit-node (node)
  "Emit NODE (a codegen-AST expression node) as a JavaScript expression string.
Any node kind outside 0002's scope (node-match, node-seq, ...) signals
`unsupported' rather than emitting wrong code -- the differential suite's ally."
  (typecase node
    (ast:node-literal
     (emit-literal (ast:node-literal-value node)))

    (ast:node-variable
     (let ((value (ast:node-variable-value node)))
       ;; A builtin appearing as a bare variable is a runtime use (the static
       ;; specializer never emits its operands' dict) -> materialise it.
       (when (builtin-symbol-p value)
         (pushnew value *needed-builtins* :test #'eq))
       (mangle value)))

    (ast:node-abstraction
     (emit-curried-abstraction (ast:node-abstraction-vars node)
                               (emit-node (ast:node-abstraction-subexpr node))))

    (ast:node-let
     ;; Coalton `let` is an expression; lower to a self-invoking arrow whose
     ;; block introduces the bindings as `const`s. v0 emits bindings in order
     ;; (sequential, not mutually recursive -- see DEBT).
     (let ((consts (with-output-to-string (s)
                     (loop :for (name . value) :in (ast:node-let-bindings node)
                           :do (format s "const ~a = ~a; " (mangle name) (emit-node value))))))
       (format nil "(() => { ~areturn ~a; })()"
               consts (emit-node (ast:node-let-subexpr node)))))

    (ast:node-application
     (let ((rator (ast:node-application-rator node))
           (rands (ast:node-application-rands node)))
       (or (specialize-application rator rands)
           (emit-curried-call
            (emit-callee (emit-node rator) (ast:node-variable-p rator))
            (mapcar #'emit-node rands)))))

    (ast:node-direct-application
     ;; A saturated call of a known function. Same curried convention as above;
     ;; the rator is an identifier, not a node.
     (emit-curried-call (mangle (ast:node-direct-application-rator node))
                        (mapcar #'emit-node (ast:node-direct-application-rands node))))

    (ast:node-field
     ;; Superclass access on a dictionary record: dict.<slot>.
     (format nil "~a.~a"
             (emit-callee (emit-node (ast:node-field-dict node))
                          (ast:node-variable-p (ast:node-field-dict node)))
             (mangle (ast:node-field-name node))))

    (t (unsupported "codegen node ~a" (type-of node)))))

;;; --- Typeclasses: dictionaries as plain records ----------------------------
;;; A dictionary is a plain JS record (PureScript's shape, zero runtime). For a
;;; class C with superclass slots S0.. and methods m0.., we emit:
;;;   - a constructor, curried over (S0.., m0..), returning the record;
;;;   - one accessor per method: `(dict) => dict.<key>`.
;;; Field keys are the mangled slot/method symbols. Constructor, accessor, and
;;; the instance code that reads/writes them all derive keys from the same
;;; symbols via `mangle`, so they agree by construction.

(defun class-field-keys (class)
  "Ordered dictionary field keys for CLASS: superclass slots then methods."
  (append (mapcar (lambda (slot) (mangle (cdr slot)))
                  (tc:ty-class-superclass-dict class))
          (mapcar (lambda (m) (mangle (tc:ty-class-method-name m)))
                  (tc:ty-class-unqualified-methods class))))

(defun emit-class (class)
  "Emit CLASS's dictionary constructor and one accessor per method."
  (let* ((ctor (mangle (tc:ty-class-codegen-sym class)))
         (keys (class-field-keys class))
         (params (loop :for i :below (length keys) :collect (format nil "d~a" i))))
    (with-output-to-string (out)
      (format out "export const ~a = ~a({ ~{~a~^, ~} });~%"
              ctor
              (if params (format nil "~{(~a) => ~}" params) "() => ")
              (mapcar (lambda (k p) (format nil "~a: ~a" k p)) keys params))
      (loop :for m :in (tc:ty-class-unqualified-methods class)
            :for key := (mangle (tc:ty-class-method-name m))
            :do (format out "export const ~a = (dict) => dict.~a;~%" key key)))))

(defun emit-instance (instance env)
  "Emit INSTANCE's method-implementation consts, then its dictionary record.
translate-instance returns the dict binding first then the method impls; we
reverse that order so the record's initializer sees its methods already bound."
  (let ((bindings (ti:translate-instance instance env)))
    (with-output-to-string (out)
      (loop :for (sym . node) :in (rest bindings)
            :do (format out "export const ~a = ~a;~%" (mangle sym) (emit-node node)))
      (destructuring-bind (dict-sym . dict-node) (first bindings)
        (format out "export const ~a = ~a;~%" (mangle dict-sym) (emit-node dict-node))))))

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
  "Compile SOURCE-STRING (a Coalton program) to a JavaScript ES-module string.
Emission order is dependency-safe for `const` initializers: classes (functions)
-> instances (dict records call their class constructor) -> toplevel definitions
(closures, resolved at call time)."
  (declare (type string source-string))
  (multiple-value-bind (tu env) (frontend source-string)
    (let* ((*needed-builtins* nil)
           ;; Emit the body first: walking it populates *needed-builtins*, which
           ;; the preamble (emitted above the body) then materialises.
           (body (with-output-to-string (out)
                   (loop :for class :in (tc:translation-unit-classes tu)
                         :do (format out "~%~a" (emit-class class)))
                   (loop :for instance :in (tc:translation-unit-instances tu)
                         :do (format out "~%~a" (emit-instance instance env)))
                   (loop :for def :in (tc:translation-unit-definitions tu)
                         :for name := (tc:node-variable-name (tc:toplevel-define-name def))
                         :do (format out "~%~a~%"
                                     (emit-toplevel name (te:translate-toplevel def env name)))))))
      (with-output-to-string (out)
        (format out *module-header*)
        (let ((preamble (emit-builtin-preamble)))
          (unless (string= preamble "")
            (format out "~%~a" preamble)))
        (write-string body out)))))
