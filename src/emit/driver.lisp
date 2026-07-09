;;;; Driver: emit the proposal-0001 "hello" program to dist/hello.mjs.

(in-package #:vellum/emit)

(defparameter *hello-source*
  "(package vellum-hello
  (import coalton-prelude))

;; The proposal's first lesson. The type declaration keeps add2 monomorphic
;; (Integer -> Integer), which is dictionary-free -- see design.md. The bare,
;; polymorphic (define (add2 x) (+ 2 x)) would require Num-dictionary passing,
;; deferred to proposal 0002.
(declare add2 (Integer -> Integer))
(define (add2 x) (+ 2 x))"
  "The single Coalton definition the spike compiles to JavaScript.")

(defun emit-module-to-file (source-string path)
  "Emit SOURCE-STRING to PATH as a JavaScript ES module. Returns PATH."
  (ensure-directories-exist path)
  (with-open-file (out path :direction :output :if-exists :supersede
                            :if-does-not-exist :create)
    (write-string (emit-module source-string) out))
  path)

(defun emit-hello (&optional (path #p"dist/hello.mjs"))
  "Emit the proposal-0001 hello program to PATH (default dist/hello.mjs)."
  (let ((out (emit-module-to-file *hello-source* path)))
    (format t "~&;; wrote ~a~%" (truename out))
    out))
