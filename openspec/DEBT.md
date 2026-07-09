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
