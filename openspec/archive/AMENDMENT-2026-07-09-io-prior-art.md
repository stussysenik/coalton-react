# Amendment — Io adopted as prior art (2026-07-09)

> **Standalone by design.** The student is mid-flight on proposal 0001; this
> amendment is a new file so no in-progress read of `project.md` is invalidated.
> Teacher folds it into `project.md` (prior-art list + dated ledger entry) at the
> next quiet point, then moves this file to `archive/` intact. Until then, this
> file is binding as if it were in the constitution.

## Addition to "Prior art — required reading"

**Io** (Dekorte) — prototype language, Self/Smalltalk/Lisp lineage. Two hooks:

1. **Differential inheritance → builder override semantics.** An Io object
   stores only the slots where it differs from its prototype; the rest
   delegates. This is the cleanest existing formalization of "master component
   + per-instance overrides" that the visual builder (decision #6) needs:
   overrides as sparse data, lossless round-trip by construction, "reset to
   master" = slot deletion.
2. **Message-tree-as-program → Kay test precedent (axiom 8).** An Io program is
   a runtime-inspectable, rewritable tree of `Message` objects — proof outside
   Smalltalk images that a whole system can be inspected and edited from within,
   the same property our UI IR must have.

## Binding constraint on the future builder / UI-IR proposal

Instance overrides MUST be specified as **sparse delegation over the immutable
IR** (data: a link to the master node + an override set), never as runtime
prototype lookup. Ambient mutable slot resolution is hidden state and violates
axioms 3 and 4.

## What is explicitly rejected

- Io as a runtime, backend, or language target: dynamic typing forfeits the
  differentiator square (axiom 7, decision #2), and shipping its VM to the
  browser is precisely what the emitter strategy exists to avoid.
- Prototype delegation as an *execution model* anywhere in vellum. We take the
  representation, not the semantics.
