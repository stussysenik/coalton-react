# Vellum — Project Constitution

> Working codename: **vellum** — a writing surface durable enough to be scraped and
> rewritten for centuries without losing the layers beneath. Rename freely; the
> constitution survives the name.

**Mission.** Tame Coalton for the web world. A sovereign full-stack kernel — typed
functional lisp from database to pixel — built to be worked in for 5+ years, where
no line written is ever lost. Sovereign toolchain first (A); public framework
emergent (B). Peer set: Next.js, Nuxt, SvelteKit, Redwood. Differentiator: the
unoccupied square — **statically typed + macros + live-image server + JS target**.

This document is append-only in spirit: decisions are superseded by later dated
entries, never edited away. Completed specs move to `archive/`, never deleted.

---

## Axioms

1. **Code is a sacred liability.** LOC is debt. Small kernel, decided defaults,
   essentialism. The Rails lesson: velocity comes from decisions already made.
2. **Web standards are the substrate.** Custom elements, `fetch`, `EventSource`,
   ES modules, CSS. Standards are the only timeless dependency.
3. **Immutable by default.** Mutability is explicit, branded, opt-in — never ambient.
4. **UI = f(state).** State is one serializable immutable value; changes are typed
   messages through pure functions (TEA semantics). Rendering strategy is
   replaceable internals; the semantic contract is the 5-year promise.
5. **Responsive by default.** Unresponsive layout is a type-level opt-in, not a
   default. Breakpoints generalize to *environments*: phone / tablet / desktop /
   spatial (handheld, desk, room-scale), car.
6. **Two-layer rendering doctrine.** DOM owns structure, text, accessibility —
   never the Flutter-web sin of painting fake widgets into a canvas. SDF owns
   geometry: shapes, effects, icons, the builder canvas, and *all* rendering on
   targets that have no DOM. One typed token system feeds both renderers.
7. **Typed everything.** No ambient untyped FFI hole, ever. Foreign code enters
   through typed declarations only.
8. **The Kay test.** Every layer must be inspectable and editable from within the
   system itself: devtools render the IR, the builder edits the IR, the REPL talks
   to the live server image. A tool for the modern, in Alan Kay's sense.
9. **Text-first formats.** Canonical encodings are self-describing, human-readable,
   diffable (s-expression / JSON-mappable, schema-defined). Binary codecs are
   optimizations behind an interface, added later or never.
10. **The creation problem is first-class.** A text-interview scaffolder
    (answer a few questions → whole working project) is a core deliverable.
    As much 1-click magic as honesty allows.
11. **Portable-subset discipline.** Code targeting both runtimes uses a defined
    subset with pinned semantics. A differential test suite (same program on SBCL
    and V8, outputs must match exactly) guards it from day one.
12. **Binary truth.** No success claim without terminal-verified proof. Bug fixes:
    failing repro first, then the smallest fix, then the same repro green.
13. **Debt is gauged in years.** Every accepted shortcut is recorded in `DEBT.md`
    with its repayment horizon. Invisible debt compounds; visible debt ages honestly.

## Foundations vocabulary

Components are ASTs. The reactive dependency graph is a DAG with topological
scheduling. State transitions are typed discrete processes — TEA messages form a
state machine. Data-oriented: code separate from data, generic immutable
structures. Dependency injection the FP way: capabilities as typeclass
dictionaries / reader-style parameters — no container magic, DI you can read.
Scala-book toolkit (typeclasses, HKT, laws) is already native Coalton; use it.

---

## Decision ledger (founding interview, 2026-07-09)

| # | Question | Decision |
|---|----------|----------|
| 1 | Win condition | **A-first, B-emergent.** Sovereign production toolchain; community optional, never foreclosed. |
| 2 | Browser strategy | **Coalton→JS emitter.** A second codegen backend from Coalton's *typed IR* to ES modules. SBCL stays the build host; macros expand in Lisp at build time; the browser never needs a Lisp. Gleam-style two-target play. |
| 3 | Server runtime | **Dual-runtime.** Server runs native on SBCL (live REPL into production images — the capability no peer has). Browser runs emitted JS. Shared domain code in the portable subset. JS-everywhere deploy mode is a supported *later* mode, not the foundation. |
| 4 | UI representation | **Semantic serializable UI IR + namespaced platform escapes.** Core nodes are semantic (`stack`, `text`, `pressable`, …); `html:*` nodes are legal but narrow the type: `Ui Portable` vs `Ui Web`. Portability is enforced by the typechecker, not convention. The IR is simultaneously: emitter render target, streaming wire format, SSG pre-HTML, and the year-5 spatial projector's input. |
| 5 | Reactivity | **TEA semantics over signal-capable internals, two stages.** Public model: one immutable state value, typed messages, pure update — replayable, time-travel, serializable. Stage 1 ships simple diffing; stage 2 swaps internals to fine-grained signals without changing the public contract. |
| 6 | Builder mandate | **Visual builder is a headline deliverable.** Canvas and code are two editors of the same IR — lossless round-trip *by construction*, not export. Design-tool-grade precision (rulers, snap grids, alignment, infinite zoom) lives in the builder's SDF canvas — design-time geometry, zero runtime cost to shipped apps. |
| 7 | Layout | **CSS-shaped semantic core + opt-in constraint layer.** Typed flex/grid abstraction projects 1:1 to CSS on web (browser does the work; Yoga/Taffy prove portability elsewhere). A solver-backed `constrain` container exists, fenced and branded heavier. Responsive by default (axiom 5). |
| 8 | Styling | **Typed design-token style data; utility dialects as compile-time macros.** Canonical styles are typed data over a token layer (spacing/type/color/breakpoints). Web projector compiles them to atomically-deduplicated on-demand CSS (Uno's engine trick, fed by typed data). Tachyons/Uno "toggle" = two author-facing dialect macros over one token system; typos are type errors. Tokens also parameterize SDF materials — one token system, two renderers. |
| 9 | JS/TS interop | **Typed foreign declarations are law; `.d.ts` ingestion is the assistant.** Import: explicit typed bindings (Gleam/PureScript lineage); the binding generator compiles `.d.ts` → draft Coalton bindings for human/student blessing — promoted early per the 1-click-magic axiom. Export: clean tree-shakeable ES modules + generated `.d.ts` + custom elements — infiltrate existing production apps, never demand rewrites. Python interop follows the same doctrine later. |
| 10 | Transport | **Web standards only.** SSE (`EventSource`) is the streaming default; WebSocket opt-in for bidirectional apps; `fetch` for intents. *(Teacher's prerogative — vetoable.)* |
| 11 | Verification | **Differential suite + binary truth.** Every portable program runs on both targets; outputs must match exactly. Every milestone gates on a green terminal proof and ends in a usable artifact. *(Teacher's prerogative.)* |
| 12 | Rendering doctrine | **SDF-based + respect DOM** (axiom 6). Creative coding — canvas, WebGPU, shaders, generative work — is a first-class citizen of the SDF layer. |

## Prior art — required reading

ClojureScript (whole-program lisp→JS, 15 years of proof) · **PureScript (closest
cousin: typeclass dictionary-passing to JS — our emitter's direct precedent)** ·
Gleam (small typed two-target language, solo-lead to 1.0) · Fennel (minimal-emitter
aesthetic) · Parenscript (cautionary: transpile without semantics = leaky forever) ·
Elm (framework-language fusion, TEA) · Scala.js (typed big-language JS target,
the expensive road) · Guile Hoot / WASM-GC (plausible third backend, year 4+) ·
Cassowary/AutoLayout (constraint layer) · UnoCSS engine, Tachyons philosophy ·
Figma's rendering architecture (builder canvas) · Smalltalk (the Kay test) ·
**Io** (differential inheritance → builder override semantics; message-tree
introspection → Kay-test precedent; adopted 2026-07-09, see archived amendment) ·
**Cargo (cargo.site)** — taste reference for the expressive ceiling: editorial
typography, overlap, unconventional grids; adopted 2026-07-09 as the fidelity
benchmark, not a product to clone (see ledger #14).

## Decision ledger — dated amendments

| # | Date | Question | Decision |
|---|------|----------|----------|
| 13 | 2026-07-09 | Io prior art | **Adopted** (see `archive/AMENDMENT-2026-07-09-io-prior-art.md`, binding text preserved there). Builder instance overrides MUST be sparse delegation over the immutable IR — data, never runtime prototype lookup. Io as runtime/target: rejected. |
| 14 | 2026-07-09 | Win-condition benchmark | **The design gauntlet.** The UI layers are judged by 1:1 recreations of real Cargo-class designs (editorial typography, overlapping elements, unconventional grids, media-heavy pages) — committed as reference designs under `gauntlet/`, each gated by a browser-verified recreation. "1:1" means: typography (family/size/leading/tracking), layout geometry, color, media placement; scripted interaction fidelity phases in with the TEA runtime. The `html:*`/`Ui Web` escape (decision #4) is the pressure valve that makes 1:1 reachable before the semantic core covers everything; the semantic core then grows by absorbing what the gauntlet proves common. Cargo is a benchmark, not a product pivot — the builder mandate (#6) is unchanged. |
| 15 | 2026-07-09 | Roadmap resequencing | **The page before the app.** A static page needs no emitted JS — it needs the UI IR, the token/style layer, and an HTML/CSS projector, all of which run on SBCL as SSG. Therefore the page-rendering vertical slice (0004) is pulled forward to run *in parallel with* the emitter curriculum (0002), instead of serially after it. Rationale: the kernel becomes usable software (a typed SSG that ships real designs) in months, while the compiler lessons continue underneath; the two tracks meet at Y1.5 (TEA hydration of SSG pages). Supersedes the strictly serial reading of Y1 → Y1.5 → Y2 below; milestones' content is unchanged, only their concurrency. |

## Roadmap — gauged in years

- **Y1 — The Emitter.** Portable subset defined; typed-IR→ESM backend; JS runtime
  lib (currying, dictionaries, ADTs, trampolines); differential test harness;
  minimal portable stdlib. *Artifact: Coalton function running in a browser, typed
  `.d.ts` export, consumed from a TS project.*
- **Y1.5 — The Screen.** UI IR spec chapter; DOM projector; TEA runtime stage 1
  (diffing); first interactive app 100% in Coalton.
- **Y2 — The System.** Token/style layer + atomic CSS engine + responsive types;
  dialect macros (uno/tachyons); devtools overlay (IR inspector — the Kay test made
  visible); interview scaffolder v1; server layer (SSR, SSG, SSE intents loop).
- **Y2.5–3 — The Craft.** Signal internals (stage 2); SDF layer + creative-coding
  surface; builder alpha: read-only canvas → drag-n-drop IR editing; `.d.ts`
  binding assistant.
- **Y3–4 — The Reach.** Builder round-trip hardened; data connectors (Shopify,
  Notion, Slack — typed schemas over external APIs); JS-everywhere deploy mode;
  Python interop exploration.
- **Y4–5 — The Horizon.** Spatial/XR projector experiment (environments as
  breakpoints); WASM-GC backend exploration; B-phase: docs for strangers, public
  release decision.

Estimated scale: 60–80k lines + tests (calibration: ClojureScript ~40k,
PureScript ~60k, Gleam ~100k). Multi-engineer-year scope, compressed by the
teacher/student model and gated by atomic milestones so every stopping point
leaves a working tool.
