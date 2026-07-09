#!/usr/bin/env bash
# Bootstrap a clean machine (SBCL + Node LTS) to run the proposal-0001 gate.
#
# Steps: (1) vendor Coalton at the pinned commit, (2) ensure Quicklisp is
# available to resolve Coalton's dependency tree, (3) warm the build so the
# first `make emit-hello` is not surprised by a multi-minute compile.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

# The single source of truth for the pinned Coalton revision. Changing this is
# a deliberate upgrade -- it shows up as a diff and belongs to a proposal.
COALTON_REPO="https://github.com/coalton-lang/coalton"
COALTON_COMMIT="03648698486fa48755471aef3afe23fffe99a431"

echo ">> [1/3] vendoring Coalton @ ${COALTON_COMMIT:0:12}"
if [ ! -d vendor/coalton/.git ]; then
  git clone "$COALTON_REPO" vendor/coalton
fi
git -C vendor/coalton fetch --quiet origin "$COALTON_COMMIT" 2>/dev/null || true
git -C vendor/coalton checkout --quiet "$COALTON_COMMIT"
echo "   pinned at $(git -C vendor/coalton rev-parse --short HEAD)"

echo ">> [2/3] ensuring Quicklisp"
if { [ -n "${VELLUM_QL:-}" ] && [ -f "$VELLUM_QL" ]; } \
   || [ -f "$HOME/quicklisp/setup.lisp" ] \
   || [ -f "$ROOT/.quicklisp/setup.lisp" ]; then
  echo "   found existing Quicklisp"
else
  echo "   bootstrapping Quicklisp into .quicklisp/"
  curl -sSLo /tmp/quicklisp.lisp https://beta.quicklisp.org/quicklisp.lisp
  "${SBCL:-sbcl}" --non-interactive --load /tmp/quicklisp.lisp \
    --eval "(quicklisp-quickstart:install :path \"$ROOT/.quicklisp/\")" \
    --eval '(uiop:quit 0)'
fi

echo ">> [3/3] warming the build (first Coalton compile can take a few minutes)"
"${SBCL:-sbcl}" --non-interactive --load scripts/boot.lisp --eval '(uiop:quit 0)'

echo ">> setup complete. Try: make emit-hello && make diff-test"
