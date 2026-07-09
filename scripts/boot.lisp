;;;; Shared SBCL bootstrap for vellum-emit.
;;;;
;;;; Loads Quicklisp (to resolve Coalton's dependency tree), registers the
;;;; vendored, pinned Coalton and this project with ASDF, then loads the
;;;; vellum-emit system. Every Makefile target loads this first.

(require :asdf)

;;; scripts/boot.lisp -> scripts/ -> project root.
(defparameter *project-root*
  (uiop:pathname-parent-directory-pathname
   (uiop:pathname-directory-pathname *load-truename*)))

;;; Locate Quicklisp: $VELLUM_QL, then project-local ./.quicklisp, then ~/quicklisp.
(let* ((candidates
         (remove nil
                 (list (uiop:getenv "VELLUM_QL")
                       (merge-pathnames ".quicklisp/setup.lisp" *project-root*)
                       (merge-pathnames "quicklisp/setup.lisp" (user-homedir-pathname)))))
       (setup (find-if #'probe-file candidates)))
  (unless setup
    (format *error-output*
            "~&FATAL: Quicklisp not found. Run `make setup` first.~%  looked in: ~{~a~^, ~}~%"
            candidates)
    (uiop:quit 2))
  (load setup))

;;; Register vendored Coalton and this project root with ASDF.
(pushnew (merge-pathnames "vendor/coalton/" *project-root*)
         asdf:*central-registry* :test #'equal)
(pushnew *project-root* asdf:*central-registry* :test #'equal)

(handler-bind ((warning #'muffle-warning))
  (funcall (read-from-string "ql:quickload") :coalton :silent t)
  (asdf:load-system :vellum-emit))
