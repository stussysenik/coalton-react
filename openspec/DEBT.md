# Technical Debt Ledger

Every accepted shortcut is recorded here when it is taken, with a repayment
horizon **gauged in years**. Entries are appended, never deleted; repayment is
recorded as a dated strikethrough with a pointer to the repaying proposal.

Rules:
- An entry is written in the same commit that introduces the debt.
- Horizon is honest: "when it hurts" is not a horizon.
- Debt without an entry, discovered later, is filed with horizon **0** (repay now).

| Date | Debt | Why accepted | Horizon | Repaid by |
|------|------|--------------|---------|-----------|
| 2026-07-09 | TEA runtime ships stage 1 (vdom-style diffing), not fine-grained signals | Public semantics are the contract; internals swap later without breaking apps | ~2y (Y2.5 signal upgrade) | — |
| 2026-07-09 | JS numeric semantics initially pinned to `f64` + `BigInt` for `Integer`, no full CL numeric tower in browser | Full tower (ratios, complex) is stdlib work that blocks nothing early | ~3y | — |
| 2026-07-09 | Constraint-layout container deferred; flex/grid semantics only at first | Fenced opt-in layer by design; builder precision tools don't need runtime solver | ~2.5y | — |
| 2026-07-09 | ~~Emitter (0001) handles only monomorphic primitive instances (`Num Integer` via native `+`); general typeclass **dictionary passing to JS** is not emitted~~ | Dictionaries are the compiler's core mechanism and deserve their own lesson; spike buys the seam first (see 0001/design.md §4) | ~0.5y (proposal 0002) | **0002** (2026-07-09): general application, `let`, user classes/instances as records, `node-field`, and Num Integer materialisation — `make diff-test` green incl. two-instance dispatch |
| 2026-07-09 | Not Quicklisp-free: Coalton's dependency tree is resolved via Quicklisp at load time, not fully vendored under `vendor/` | Vendoring ~20 transitive deps is yak-shaving that blocks nothing; `make setup` bootstraps Quicklisp on a clean machine | ~1.5y | — |
| 2026-07-09 | `vendor/coalton/` is git-ignored + fetched at a pinned commit by `scripts/setup.sh`, not committed in-tree | Keeps the kernel small (axiom 1) while preserving the pin + deliberate-upgrade intent; pending teacher ratification (0001/design.md §6) | ~1y | — |
| 2026-07-09 | Showcase (0003) "guarantee" strip embeds the SBCL(Coalton) side of the differential as a build-captured constant (`add2(40)="42"`), not recomputed in-page | A browser can't host SBCL; the honest live half (V8) is computed from the real module, and the constant is the gate's captured output. Full liveness needs a served endpoint carrying gate results | ~2y (Y2 server layer) | — |
| 2026-07-09 | Emitter (0002) materialises the prelude's `Num Integer` / `Eq Integer` dictionaries as hand-written JS templates recognised by symbol, rather than deriving them from Coalton's compiled prelude instances | Reconstructing arbitrary prelude instances means emitting the prelude itself (a much larger lesson); these two integer dicts unblock dynamic dispatch on `Integer` — 0001's polymorphic `add2` — now, and user-defined classes/instances already emit generically | ~1y (prelude-emission proposal) | — |
| 2026-07-09 | Emitter `node-let` emits bindings sequentially (`const` in eval order), not as a mutually-recursive `letrec` | Coalton `let` is letrec, but the emitted sequential form is correct for non-recursive and forward-only bindings; mutual recursion in a `let` is rare and unexercised. Fix needs hoisting or thunking | ~1.5y | — |
