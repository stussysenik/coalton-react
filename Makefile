# vellum — proposal 0001 (hello-emitter) gate.
#
#   make setup       vendor + pin Coalton, ensure Quicklisp, warm the build
#   make emit-hello  emit dist/hello.mjs from Coalton typed IR
#   make diff-test   run the differential suite (SBCL Coalton == V8 emitted)
#   make clean       remove build outputs

SBCL ?= sbcl
BOOT := scripts/boot.lisp

.PHONY: setup emit-hello diff-test clean

setup:
	@scripts/setup.sh

emit-hello:
	@$(SBCL) --non-interactive --load $(BOOT) \
		--eval '(vellum/emit:emit-hello)' \
		--eval '(uiop:quit 0)'
	@node --check dist/hello.mjs && echo ">> dist/hello.mjs is valid JavaScript"

diff-test:
	@$(SBCL) --non-interactive --load $(BOOT) \
		--load test/differential/harness.lisp \
		--eval '(uiop:quit (if (vellum/differential:run-suite) 0 1))'

clean:
	rm -rf dist
