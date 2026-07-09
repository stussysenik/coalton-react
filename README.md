# vellum

A sovereign full-stack kernel that tames [Coalton](https://coalton-lang.github.io)
— typed functional lisp — for the web world: one language from live SBCL server
image to browser pixel, built on web standards, immutable by default, designed to
be worked in for decades.

**Start here:** [`openspec/project.md`](openspec/project.md) — the constitution,
decision ledger, and roadmap. Then [`openspec/AGENTS.md`](openspec/AGENTS.md) for
the teacher/student build protocol.

Spec-first, append-only: nothing in `openspec/` is ever deleted.

## See it run

The Y1 artifact — a Coalton function running in a browser:

```sh
make setup    # first run only: pin Coalton, bootstrap Quicklisp
make serve    # emit dist/vellum.mjs and serve the showcase on :8000
# open http://localhost:8000/showcase/
make diff-test  # prove SBCL(Coalton) ≡ V8(emitted), exact match
```

The [`showcase/`](showcase/) page is hand-written web standards (no framework, no
bundler) that imports the **real** emitted ES module and runs the compiled
functions live. Proposal [`0003`](openspec/archive/0003-browser-showcase/).

## Where it is going next

Two open proposals, two parallel tracks (ledger #15 in the constitution):

- [`0002`](openspec/changes/0002-dictionary-passing/) — the emitter learns
  general calls, `let`, and typeclass **dictionary passing** to JS.
- [`0004`](openspec/changes/0004-the-page/) — UI IR + tokens + HTML/CSS
  projector on SBCL, gated by the **design gauntlet**: real Cargo-class
  designs recreated 1:1 (ledger #14).
