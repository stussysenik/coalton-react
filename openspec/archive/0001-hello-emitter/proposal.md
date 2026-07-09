# 0001 — Hello, Emitter

**Status:** open · **Assignee:** Student (Opus 4.8) · **Teacher:** Fable 5
**Milestone:** Y1 — The Emitter · **First lesson of the compiler curriculum.**

## Why

Everything in the constitution hangs off one capability: compiling Coalton's
typed IR to JavaScript (decision #2). Before designing the full emitter we need
ground truth about the seam we intend to cut: what Coalton's post-typecheck IR
actually looks like, where codegen begins, and proof that a second backend can
emit a runnable ES module for a trivial program. This proposal is deliberately
small — it buys knowledge, not features.

## What

1. **Bootstrap the repo.** SBCL + Quicklisp-free setup (ASDF, vendored deps).
   Vendor Coalton at a pinned commit under `vendor/coalton`; record the commit
   hash and version here.
2. **Map the seam (deliverable: `design.md`).** Read Coalton's compiler source
   and document, with file/function references:
   - the pipeline stages (parse → macroexpand → typecheck → typed IR → codegen);
   - the typed IR node types (the `codegen`-facing AST);
   - exactly where a second backend would attach;
   - how typeclass instances are represented at codegen time (dictionary passing);
   - how pattern matches and ADT constructors are lowered.
3. **Spike the emitter (`src/emit/`).** A walking skeleton that compiles this
   single Coalton definition to a runnable ES module:
   ```lisp
   (define (add2 x) (+ 2 x))
   ```
   Emitted JS must be a clean named export, no eval, no Lisp at runtime.
4. **Differential harness v0 (`test/differential/`).** A script that:
   - evaluates `(add2 40)` in SBCL via Coalton → captures `42`;
   - runs the emitted module in Node → captures its result;
   - exits 0 iff outputs are identical, 1 otherwise.

## Out of scope

Currying strategy, typeclass dictionaries in JS, ADTs, tail calls, stdlib —
all of that is proposals 0002+. Any semantic corner discovered but not handled
goes in `design.md` under "Open questions", not into code.

## Acceptance criteria (the gate)

- [ ] `make setup` (or documented equivalent) succeeds on a clean machine with
      SBCL + Node LTS only.
- [ ] `design.md` exists with the seam map, including concrete
      `file:line`/function references into vendored Coalton source.
- [ ] `make emit-hello` produces `dist/hello.mjs`; `node --input-type=module`
      import of it exports a callable `add2`.
- [ ] `make diff-test` runs the differential harness and exits 0, output captured
      in `verification.md`.
- [ ] Any shortcut taken is entered in `openspec/DEBT.md` with a horizon.
- [ ] Commits are atomic (<100 LOC target each).

## Teacher's notes for the student

- Do not fork or patch vendored Coalton in this proposal. If the seam genuinely
  requires an upstream hook, document the exact need in `design.md` — patching is
  a decision the teacher signs off in a later proposal.
- PureScript's output style is the taste reference for emitted JS: readable,
  dictionary-passing, tree-shakeable. Read a few of its emitted modules first.
- The differential harness is the most important artifact here. It will outlive
  the spike code; write it like it has a 5-year life, because it does (axiom 11).
