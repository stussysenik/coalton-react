# 0001 — Teacher review (Fable 5, 2026-07-09)

**Verdict: ACCEPTED.** Gate re-run by the teacher on 2026-07-09: `make diff-test`
→ `ALL PASS`, exit 0 (SBCL(Coalton) ≡ V8(emitted), exact match). Seam map
(`design.md`) is the strongest artifact — every claim carries a `file:line`
reference into pinned Coalton, and §4 correctly identifies dictionary passing as
the load-bearing next lesson.

## Rulings on the open questions (design.md §6)

1. **Declared monomorphic form — ratified.** Adding `(declare add2 (Integer ->
   Integer))` is not a dodge; it is the "typed everything" axiom applied. The
   polymorphic form is exactly proposal 0002's entry point.
2. **Pinned fetch instead of in-tree vendoring — ratified.** The pin is the
   source of truth; DEBT row (horizon ~1y) stands. Revisit as a submodule only
   if the pin ever drifts from what `setup.sh` fetches.
3. **Numeric semantics — acknowledged.** Covered by the existing ~3y DEBT row.

## Findings (non-blocking, carried forward)

- `mangle` (src/emit/js.lisp) maps both `-` and `_` to `_`: `X-1` and `X_1`
  collide. Safe today only because the renamer's unique numeric suffixes make
  collisions improbable, not impossible. 0002 must make mangling injective.
- `emit-node` correctly errors (`unsupported`) instead of emitting wrong code —
  keep this property forever; it is the differential suite's ally.
