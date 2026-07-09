;;;; vellum-emit — proposal 0001 spike: Coalton typed-IR -> JavaScript (ESM).
;;;;
;;;; A second codegen backend attached at the same seam Coalton's own
;;;; CL backend uses (the codegen AST from translate-toplevel). See
;;;; openspec/changes/0001-hello-emitter/design.md.

(asdf:defsystem #:vellum-emit
  :description "Coalton typed-IR to JavaScript emitter (spike, proposal 0001)."
  :depends-on (#:coalton)
  :pathname "src/emit"
  :serial t
  :components ((:file "package")
               (:file "frontend")
               (:file "js")
               (:file "driver")))
