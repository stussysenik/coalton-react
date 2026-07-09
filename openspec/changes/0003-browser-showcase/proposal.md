# Proposal 0003 — Browser Showcase (the Y1 artifact, made visible)

**Status:** open
**Author:** student (Claude Opus 4.8), at the human director's instruction
**Depends on:** 0001 (hello-emitter) — accepted, gate green
**Note on numbering:** 0002 stays reserved for the dictionary-passing lesson the
DEBT ledger already promises (row 4); this showcase, requested out of order by the
human director, takes 0003 rather than displace it.

## Why

The roadmap names the Y1 artifact literally: *"a Coalton function running in a
browser."* 0001 proved the seam — a typed Coalton IR compiled to a clean,
dependency-free ES module that V8 (Node) runs, guarded by a differential suite.
What 0001 lacks is the artifact a human can *see*: the emitted module executing
in an actual browser, driven by hand.

This proposal delivers that artifact and nothing more: a small, static,
web-standards showcase page that imports the **real** emitted module and runs it
live. No framework, no bundler, no runtime dependency — the same sovereignty the
kernel promises (axiom 1, axiom 2).

## What changes

1. **Emitter — complete the arithmetic primitives.** 0001 recognised exactly one
   primitive Num-Integer method (`+` → native `+`). This adds `-` and `*` to the
   *same* specializer table (`*primitive-binops*`). No new mechanism, no new debt
   class: still monomorphic primitive instances, still native operators, still
   differential-tested. General dictionary passing remains the reserved proposal
   0002 (DEBT row 4, ~0.5y).

2. **A showcase program.** `*showcase-source*` — one Coalton module defining
   `add2` (from 0001), and curried binary `add`/`sub`/`mul`, plus unary `square`.
   Emitted to `dist/vellum.mjs` via `make showcase`.

3. **Differential suite grows (data, not code).** New cases for `sub` and `mul`
   (curried) keep every emitted showcase function under the SBCL ≡ V8 gate. The
   harness's per-case call becomes a left fold, so curried application
   (`sub(10)(4)`) is expressed uniformly with unary (`add2(40)`).

4. **The web app.** `showcase/index.html` + `showcase/app.mjs`: a static
   "compiler playground" that (a) shows the Coalton source, (b) fetches and
   displays the *actual* emitted `dist/vellum.mjs` it is about to run, (c) runs
   the compiled functions live — an interactive calculator over `add`/`sub`/`mul`
   plus the differential invariant `add2(40) = 42` proven in-page.

## Out of scope (unchanged from 0001)

Typeclass dictionary passing to JS · ADTs · the UI IR / DOM projector (that is
the Y1.5 lesson) · any Lisp at runtime. The page is hand-written web standards;
only the *compiled functions* come from Coalton. Vellum does not yet emit UI.

## Acceptance criteria (binary truth)

- `make emit-hello` exits 0; `dist/hello.mjs` is valid JS (0001 unbroken).
- `make showcase` exits 0; `dist/vellum.mjs` is valid JS (`node --check`).
- `make diff-test` exits 0; suite reports `ALL PASS` for `add2`, `sub`, `mul`
  (SBCL(Coalton) ≡ V8(emitted), exact string match).
- The page loads in a real browser (chrome-devtools), imports the emitted module,
  and the calculator computes `6 × 7 = 42` from the compiled `mul`; the
  differential-invariant strip reads `add2(40) = 42 ✓`. Console is clean.
- Captured output in `verification.md`.
