;;;; The compiler seam.
;;;;
;;;; This is a faithful mirror of coalton-impl/entry:entry-point, stopping at
;;;; the point where it hands a typechecked translation unit to the Common Lisp
;;;; backend (codegen:compile-translation-unit). That hand-off is exactly where
;;;; a second backend attaches: instead of emitting CL, we walk the same typed
;;;; codegen AST (translate-toplevel) and emit JavaScript.
;;;;
;;;; Coupling to Coalton internals is intentional and safe: Coalton is vendored
;;;; and pinned (see openspec/AGENTS.md); upgrades are deliberate, via proposal.

(in-package #:vellum/emit)

(defun frontend (source-string)
  "Parse and typecheck SOURCE-STRING, returning (values translation-unit env).

Mirrors entry:entry-point up to the codegen hand-off. Does not mutate
entry:*global-environment* (unlike coalton-toplevel), so emitting a program
never pollutes the live image."
  (declare (type string source-string)
           (values tc:translation-unit tc:environment &optional))
  (let ((source (source:make-source-string source-string :name "vellum-emit")))
    (with-open-stream (stream (source:source-stream source))
      (parser:with-reader-context stream
        (let* ((program (parser:read-program stream source ':file))
               (*package* (parser:program-lisp-package program))
               (program (parser:rename-variables program))
               (env entry:*global-environment*))
          (setf (parser:program-defines program)
                (tc:resolve-control-flow (parser:program-defines program)))
          (setf (parser:program-instances program)
                (tc:resolve-control-flow (parser:program-instances program)))
          (multiple-value-bind (type-definitions instances env)
              (tc:toplevel-define-type (parser:program-types program)
                                       (parser:program-structs program)
                                       (parser:program-type-aliases program)
                                       env)
            (multiple-value-bind (class-definitions env)
                (tc:toplevel-define-class (parser:program-classes program) env)
              (let ((all-instances
                      (append instances
                              (parser:program-instances program)
                              (tc:derive-class-instances (parser:program-types program)
                                                         (parser:program-structs program)
                                                         env))))
                (multiple-value-bind (ty-instances env)
                    (tc:toplevel-define-instance all-instances env)
                  (multiple-value-bind (toplevel-definitions env)
                      (tc:toplevel-define (parser:program-defines program)
                                          (parser:program-declares program)
                                          env)
                    (let ((toplevel-instances
                            (tc:toplevel-typecheck-instance ty-instances all-instances env)))
                      (setf env (tc:toplevel-specialize
                                 (parser:program-specializations program) env))
                      (let ((tu (tc:make-translation-unit
                                 :types type-definitions
                                 :definitions toplevel-definitions
                                 :classes class-definitions
                                 :instances toplevel-instances
                                 :lisp-forms (parser:program-lisp-forms program)
                                 :package *package*)))
                        (analysis:analyze-translation-unit tu env)
                        (values tu env)))))))))))))

(defun codegen-definitions (source-string)
  "Return a list of (NAME . CODEGEN-NODE) for each toplevel define in
SOURCE-STRING, where CODEGEN-NODE is the typed codegen AST produced by
translate-toplevel -- the same IR Coalton's CL backend consumes."
  (declare (type string source-string)
           (values list &optional))
  (multiple-value-bind (tu env) (frontend source-string)
    (loop :for def :in (tc:translation-unit-definitions tu)
          :for name := (tc:node-variable-name (tc:toplevel-define-name def))
          :collect (cons name (te:translate-toplevel def env name)))))
