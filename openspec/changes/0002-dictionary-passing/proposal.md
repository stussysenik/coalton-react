# 0002 — Dictionaries, or: the emitter learns to call a function

**Status:** open · **Assignee:** Student (Opus 4.8) · **Teacher:** Fable 5
**Milestone:** Y1 — The Emitter · **Depends on:** 0001 (accepted, archived)
**Repays:** DEBT row 4 (monomorphic-only emitter, horizon ~0.5y — due now).

## Why

The kernel today compiles exactly five arithmetic functions. `emit-node` signals
`unsupported` for *any* application that is not a recognised primitive binop —
one user function cannot call another. `(square (add2 x))` does not compile.
That is the precise boundary between a compiler demo and a compiler.

0001's seam map (§4) already located everything this lesson needs: a typeclass
constraint becomes a hidden dictionary parameter; method calls take the
dictionary as their first operand; numeric literals lower through `fromInt`;
statically-resolved instances arrive as global `node-variable`s; superclass
access is `node-field`. PureScript proved the JS shape twenty years’ worth:
dictionaries are plain records, instances are exported consts, zero runtime
library. We follow that shape exactly.

## What

1. **Injective mangling** (review finding, 0001). `X-1` and `X_1` must not
   collide. Deterministic, readable scheme; property-tested (a handful of
   adversarial pairs suffice).
2. **General application.** Emit `node-application` as curried calls
   `f(a)(b)`, and `node-direct-application` as the saturated call it is.
   User-to-user composition compiles.
3. **Local bindings.** `node-let` → JS (IIFE-free where possible; `const` in an
   arrow body block is acceptable and readable).
4. **Dictionary passing.** The polymorphic `(define (add2 x) (+ 2 x))` — 0001's
   original target, no `declare` — compiles:
   - class methods → field access on a dictionary record;
   - instance definitions → exported const records (including `Num Integer`,
     which the specializer previously hid);
   - constrained functions → leading dictionary parameter(s);
   - `fromInt` literal lowering honoured;
   - `node-field` (superclass access) emitted.
   The primitive specializer from 0001 **stays** — it is the fast path, exactly
   as Coalton's own CL backend treats it. Dictionaries are the general path.
5. **Differential cases (data).** New cases, each SBCL ≡ V8 gated:
   composition (`square (add2 x)`), a `let` body, a **user-defined class with
   two instances** dispatched polymorphically (proves real dispatch, not
   specializer luck), and a literal that must route through `fromInt`.

## Out of scope

ADTs and pattern matching (`node-match` — that is 0005's lesson, already mapped
in 0001 design §5) · strings · the UI IR (0004, parallel track per ledger #15) ·
tail calls · any runtime library (if one seems needed, stop and write it up —
PureScript needs none for this feature set, so neither should we).

## Acceptance criteria (the gate)

- [x] `make diff-test` exits 0, `ALL PASS`, including the new case
      families above; output captured in `verification.md`.
- [x] The undeclared polymorphic `add2` from 0001's proposal compiles and runs
      identically on both targets (`poly-add2-via-use` → 42/42).
- [x] Emitted JS remains dependency-free ES modules, no eval, readable
      (PureScript as taste reference); `node --check` clean.
- [x] `emit-node` still signals `unsupported` for anything outside scope —
      never wrong code (verified on `node-match`).
- [x] Mangling injectivity demonstrated in the test run (21/21 distinct).
- [x] Shortcuts → `DEBT.md` with horizons; commits atomic.
- [x] On green: strike DEBT row 4 with a pointer to this proposal.

> **Findings for the teacher's review** (see `design.md`): (§3) saturated
> user calls surface as `node-application`, not `node-direct-application`, in
> this pinned Coalton — the direct-app branch is defensive/unexercised. (§5)
> `Num Integer` is materialised as a hand-written template (DEBT ~1y), the
> reading sanctioned by task 4. (§2) calling convention diverges from 0001 to
> uniformly curried.

## Teacher's notes

- Read PureScript's emitted output for a typeclass-heavy module *first*, then
  write `design.md` §1 as a one-page mapping: their shape → ours. Divergences
  need a sentence of justification each.
- The two-instance dispatch case is the heart of the gate. If the specializer
  can see through your test program, the test program is too weak.
- Expect `node-direct-application` to carry the dictionary in `rands` the same
  way `node-application` does; verify against `translate-expression.lisp` and
  document the finding either way.
