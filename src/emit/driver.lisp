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

(defparameter *showcase-source*
  "(package vellum-showcase
  (import coalton-prelude))

;; The 0001 lesson, carried forward.
(declare add2 (Integer -> Integer))
(define (add2 x) (+ 2 x))

;; Curried binary arithmetic over the primitive Num Integer instance. Written in
;; explicit curried form -- (fn (y) ...) -- which this pinned Coalton accepts and
;; which shows currying honestly (see 0003/design.md sec. 2). Each emits nested
;; arrows: (x) => (y) => (x OP y).
(declare add (Integer -> Integer -> Integer))
(define (add x) (fn (y) (+ x y)))

(declare sub (Integer -> Integer -> Integer))
(define (sub x) (fn (y) (- x y)))

(declare mul (Integer -> Integer -> Integer))
(define (mul x) (fn (y) (* x y)))

;; A unary function that reuses a bound variable in both operands.
(declare square (Integer -> Integer))
(define (square x) (* x x))"
  "The Coalton module the browser showcase compiles and runs (proposal 0003).")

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

(defun emit-showcase (&optional (path #p"dist/vellum.mjs"))
  "Emit the proposal-0003 showcase program to PATH (default dist/vellum.mjs).
Also drops the exact Coalton source beside it (dist/showcase.coal) so the browser
showcase can display the true input it was compiled from -- no second copy."
  (let ((out (emit-module-to-file *showcase-source* path))
        (src (merge-pathnames "showcase.coal" path)))
    (with-open-file (o src :direction :output :if-exists :supersede
                           :if-does-not-exist :create)
      (write-string *showcase-source* o))
    (format t "~&;; wrote ~a~%;; wrote ~a~%" (truename out) (truename src))
    out))
