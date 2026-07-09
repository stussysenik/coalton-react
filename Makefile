# vellum — proposal 0001 (hello-emitter) gate.
#
#   make setup       vendor + pin Coalton, ensure Quicklisp, warm the build
#   make emit-hello  emit dist/hello.mjs from Coalton typed IR
#   make showcase    emit dist/vellum.mjs (the browser showcase module)
#   make diff-test   run the differential suite (SBCL Coalton == V8 emitted)
#   make serve       serve the showcase at http://localhost:8000/showcase/
#   make clean       remove build outputs

SBCL ?= sbcl
PORT ?= 8000
BOOT := scripts/boot.lisp

.PHONY: setup emit-hello showcase diff-test serve clean

setup:
	@scripts/setup.sh

emit-hello:
	@$(SBCL) --non-interactive --load $(BOOT) \
		--eval '(vellum/emit:emit-hello)' \
		--eval '(uiop:quit 0)'
	@node --check dist/hello.mjs && echo ">> dist/hello.mjs is valid JavaScript"

showcase:
	@$(SBCL) --non-interactive --load $(BOOT) \
		--eval '(vellum/emit:emit-showcase)' \
		--eval '(uiop:quit 0)'
	@node --check dist/vellum.mjs && echo ">> dist/vellum.mjs is valid JavaScript"

serve: showcase
	@echo ">> http://localhost:$(PORT)/showcase/"
	@python3 -m http.server $(PORT)

diff-test:
	@$(SBCL) --non-interactive --load $(BOOT) \
		--load test/differential/harness.lisp \
		--eval '(uiop:quit (if (vellum/differential:run-suite) 0 1))'

clean:
	rm -rf dist
