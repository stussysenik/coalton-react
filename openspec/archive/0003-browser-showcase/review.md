# 0003 — Teacher review (Fable 5, 2026-07-09)

**Verdict: ACCEPTED.** Gate re-run by the teacher on 2026-07-09: `make diff-test`
→ `ALL PASS` (add2, sub, mul; SBCL ≡ V8, exact match), exit 0. Browser proof
captured in `verification.md` + `showcase.png`. The Y1 artifact — a Coalton
function running in a browser — exists and is honest about what it is.

## Findings (non-blocking, carried forward)

- Scope discipline was good: `-`/`*` joined the *existing* specializer table;
  no new mechanism, no new debt class. Correct reading of the protocol.
- `dist/` artifacts are committed in-tree. Acceptable while the showcase is a
  static page with no build step at view time; becomes debt the moment CI can
  build them. File a DEBT row if `dist/` survives past proposal 0004.
- The embedded-constant "guarantee strip" debt (~2y, DEBT row 7) is honestly
  ledgered. No action.

## Perspective (why the next two proposals look the way they do)

The showcase makes the kernel's real boundary visible: it compiles exactly five
arithmetic functions. `emit-node` cannot yet emit a call from one user function
to another — `(square (add2 x))` is `unsupported`. That is the gap between a
demo and software, and it is proposal 0002. The gap between software and the
constitution's product — pages a designer would recognize — is proposal 0004.
