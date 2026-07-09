;;;; Package for the Coalton -> JavaScript emitter spike.

(defpackage #:vellum/emit
  (:use #:cl)
  (:local-nicknames
   (#:parser   #:coalton-impl/parser)
   (#:tc       #:coalton-impl/typechecker)
   (#:source   #:coalton-impl/source)
   (#:analysis #:coalton-impl/analysis)
   (#:entry    #:coalton-impl/entry)
   (#:ast      #:coalton-impl/codegen/ast)
   (#:te       #:coalton-impl/codegen/translate-expression)
   (#:ti       #:coalton-impl/codegen/translate-instance))
  (:export
   #:frontend                 ; FUNCTION  source-string -> (values translation-unit env)
   #:codegen-definitions      ; FUNCTION  source-string -> list of (name . codegen-node)
   #:emit-toplevel            ; FUNCTION  name, node    -> js string
   #:emit-module              ; FUNCTION  source-string -> js module string
   #:emit-module-to-file      ; FUNCTION  source-string, path
   #:emit-hello               ; FUNCTION  emit dist/hello.mjs
   #:emit-showcase            ; FUNCTION  emit dist/vellum.mjs
   #:*hello-source*           ; VARIABLE  the proposal-0001 program
   #:*showcase-source*        ; VARIABLE  the proposal-0003 program
   #:unsupported              ; CONDITION deferred-feature signal
   #:unsupported-what))       ; READER
