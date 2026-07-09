# Agent Protocol — Teacher & Student

This repository is built by a two-model classroom:

- **Teacher (Claude Fable 5):** authors change proposals, sets acceptance gates,
  reviews implementations, maintains the constitution and this protocol.
- **Student (Claude Opus 4.8):** implements exactly one proposal at a time,
  end-to-end, gated by the proposal's acceptance criteria.

## Rules (binding for all agents and humans)

1. **Spec-first, always.** No implementation work without an active proposal in
   `openspec/changes/`. Read `openspec/project.md` before any change — the
   constitution overrides taste.
2. **Append-only history.** Never delete or rewrite a spec. Completed or
   superseded proposals move to `openspec/archive/` intact. Decisions are
   superseded by dated entries, not edited.
3. **Binary truth.** A proposal is done only when its acceptance criteria pass in
   the terminal, output captured in the proposal's `verification.md`. Bug fixes:
   failing repro (exit 1) → smallest fix → same repro green (exit 0).
4. **Atomic batching.** Target <100 LOC per commit; more is a signal to decompose.
   Surgical diffs; no drive-by refactors; match existing style.
5. **Differential gate.** Any change touching the portable subset must keep the
   dual-target differential suite green (SBCL output ≡ V8 output, exact match).
6. **Debt ledger.** Every accepted shortcut gets an entry in `openspec/DEBT.md`
   with a repayment horizon gauged in years. No silent debt.
7. **The Kay test on tooling.** Prefer building introspection *inside* the system
   over external tooling when cost is comparable.
8. **Student loop (autonomous mode):** pick the lowest-numbered open proposal →
   implement task-by-task, committing atomically → run the full gate (build,
   typecheck where applicable, tests, differential suite) → write
   `verification.md` with captured output → stop. Emit `RALPH_COMPLETE` only when
   the gate is fully green.
9. **Teacher loop:** review the student's diff against the proposal; findings go
   in the proposal's `review.md`; on acceptance, move the proposal directory to
   `archive/` and open the next one.

## Layout

```
openspec/
  project.md        — constitution, decision ledger, roadmap (read first)
  AGENTS.md         — this protocol
  DEBT.md           — technical-debt ledger, gauged in years
  changes/          — open proposals: NNNN-slug/proposal.md [tasks.md, design.md,
                      verification.md, review.md]
  archive/          — completed proposals, moved intact, never deleted
```

## Environment

- Coalton is pinned and vendored (`vendor/coalton`, exact commit recorded in the
  proposal that introduces it). Upstream is pre-1.0; we upgrade deliberately via
  a proposal, never implicitly.
- Build host: SBCL. JS verification target: Node (latest LTS) as a V8 proxy;
  browsers via Playwright once the DOM projector exists.
- No `console.log`/`print` debugging left in committed code. Strict style rules
  of the host language apply.
