# 0004 — The Page (UI IR v0 + SSG projector + gauntlet entry #001)

**Status:** open · **Assignee:** Student (Opus 4.8) · **Teacher:** Fable 5
**Milestone:** Y1.5 — The Screen (pulled forward per ledger #15)
**Depends on:** 0001 only. **Deliberately independent of 0002** — this track
runs entirely on SBCL; no emitted JS is needed to render a static page.

## Why

Ledger #14 names the win condition: real Cargo-class designs recreated 1:1.
Ledger #15 observes that a static page needs none of the emitter — it needs the
UI IR (decision #4), the token layer (decision #8), and an HTML/CSS projector,
all running natively on SBCL where the *full* Coalton language is already
available. This proposal builds that vertical slice and proves it against the
first gauntlet entry. It is the moment vellum stops being a compiler exercise
and starts being software someone would use: a typed static site generator.

## What

1. **UI IR v0** (`src/ui/ir.lisp`, Coalton ADTs — native SBCL, no portable-
   subset constraint). Semantic core nodes: `stack` (flex column/row with gap,
   align, justify), `text` (with a typography style), `image`, `link`,
   `spacer`, `grid` (v0: columns + gap). Escape hatch per decision #4:
   `html:*` nodes carrying tag + typed attribute list. The IR is a plain
   serializable immutable value — no closures inside nodes (the Io amendment's
   sparse-override future depends on this being pure data).
2. **Token layer v0** (`src/ui/tokens.lisp`). Typed scales: spacing, type
   (size/leading/tracking), color, font-family, breakpoints (defined now, may
   project to nothing in v0). Styles reference tokens or branded raw values —
   a raw value is legal but visibly heavier in the source, per axiom 5's
   opt-in spirit.
3. **HTML/CSS projector v0** (`src/ui/project-html.lisp`). IR → static
   `index.html` + one CSS file. CSS is deduplicated: identical style values
   share one class (the Uno trick in miniature; full atomic engine is Y2).
   Output is hand-readable — the projector's output is documentation.
4. **Gauntlet entry #001** (`gauntlet/001-editorial/`). One real Cargo-class
   reference design, recreated in the IR:
   - `REFERENCE.md` — link to the live original + which aspects are in gauge
     (typefaces substituted with free equivalents are fine; note them);
   - reference capture kept **local/uncommitted** (third-party design; we
     commit our recreation and its screenshot, never their assets);
   - `page.lisp` — the recreation, 100% IR + tokens, `html:*` allowed;
   - the design must exercise: display typography at multiple scales, an
     overlapping/offset element, an unconventional (non-12-col) grid, and
     full-bleed media — the four things builder-template sites can't do.
5. **Fidelity gate** (`test/gauntlet/check.mjs`, driven via chrome-devtools/
   Playwright). Not a flaky full-page pixel diff: a checklist of **scripted
   structural assertions** — computed font-family/size/weight on named
   elements, bounding-box positions within ±2px of declared expectations,
   color values, media presence. Exits 0/1. Screenshot captured alongside for
   the human eye; the assertions are the binary truth.

## Out of scope

TEA runtime, events, hydration (Y1.5 proper — the tracks meet there) ·
responsiveness beyond token definitions (the *types* exist; media-query
projection is the next page proposal) · the SDF layer · the builder ·
atomic-CSS on-demand engine (Y2) · scroll/hover interaction fidelity
(phases in with TEA per ledger #14).

## Acceptance criteria (the gate)

- [ ] `make page GAUNTLET=001` emits `gauntlet/001-editorial/dist/` from
      `page.lisp`; output HTML/CSS is dependency-free web standards.
- [ ] `make gauntlet-check GAUNTLET=001` exits 0: all structural assertions
      pass in a real browser; console clean; screenshot + assertion output
      captured in `verification.md`.
- [ ] The IR value round-trips: `(parse (serialize ir))` ≡ `ir` (the wire
      format / builder / SSG triple-duty from decision #4 starts true).
- [ ] `make diff-test` still exits 0 (emitter track untouched or unbroken).
- [ ] Shortcuts → `DEBT.md`; commits atomic; no drive-by refactors of
      `src/emit/`.

## Teacher's notes

- Pick the reference design *first* and write `REFERENCE.md` before any code —
  the design chooses which IR nodes v0 needs, not the other way around.
- Resist inventing layout semantics: v0 `stack`/`grid` project 1:1 to
  flex/grid CSS (decision #7). If the reference needs absolute overlap, that
  is what the `html:*` escape is for; note each escape use in `design.md` —
  the list of escapes is the roadmap for the semantic core's growth.
- The serialization format is s-expressions (axiom 9). Keep it boring.
- If dedup CSS gets complicated, stop: v0 may ship one class per styled node
  with a DEBT row. The gauntlet gate outranks the CSS engine's elegance.
