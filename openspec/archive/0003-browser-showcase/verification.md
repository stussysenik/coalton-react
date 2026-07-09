# Verification — 0003 Browser Showcase

Binary truth: every acceptance criterion, captured from the terminal and the real
browser. Run from the committed state after `make setup`.

## Build gate (terminal)

```
$ make emit-hello
;; wrote /data/coalton-react/dist/hello.mjs
>> dist/hello.mjs is valid JavaScript
exit: 0

$ make showcase
;; wrote /data/coalton-react/dist/vellum.mjs
;; wrote /data/coalton-react/dist/showcase.coal
>> dist/vellum.mjs is valid JavaScript
exit: 0

$ make diff-test
[PASS] add2-integer
     SBCL(Coalton) => "42"
     V8(emitted)   => "42"
[PASS] sub-integer
     SBCL(Coalton) => "6"
     V8(emitted)   => "6"
[PASS] mul-integer
     SBCL(Coalton) => "42"
     V8(emitted)   => "42"
ALL PASS
exit: 0
```

0001 gate unbroken (`emit-hello` exit 0). Two new operators (`-`, `*`) enter the
differential gate as curried cases; SBCL(Coalton) ≡ V8(emitted), exact string
match, for all three functions.

## The artifact (real browser, via chrome-devtools)

Served with `make serve` (`python3 -m http.server`), driven in Chrome.

- **Page loads, imports the emitted module, console is clean.**
  `list_console_messages → <no console messages found>` after adding the inline
  favicon (the only prior message was the browser's automatic `/favicon.ico` 404).

- **The calculator runs the compiled functions.** Default state renders
  `invokes mul(6n)(7n)` → `42` — computed by `V.mul(6n)(7n)` from
  `dist/vellum.mjs`, the same module shown in the "emitted" panel.

- **Arbitrary precision through the compiled `sub`.** Filling `x = 10^40`,
  `y = 1`, operator ×→−, the live DOM read back:
  ```json
  { "call": "sub(10000000000000000000000000000000000000000n)(1n)",
    "out": "9999999999999999999999999999999999999999",
    "op":  "subtract" }
  ```
  `Integer → BigInt` holds: 10^40 − 1 is exact, no float rounding.

- **Differential invariant, live.** The guarantee strip computes `add2(40n)` with
  the imported module (`42`) and shows it against the gate-captured SBCL value
  (`42`): `SBCL ≡ V8 — exact match`.

- **No fakery.** The source panel renders `dist/showcase.coal` and the emitted
  panel renders `dist/vellum.mjs`, both `fetch`ed at runtime — what the reader
  sees is exactly what the browser imported and executed.

Screenshot: `openspec/changes/0003-browser-showcase/showcase.png` (full page).

## Reproduce

```
make setup      # first run only (pins Coalton, bootstraps Quicklisp)
make serve      # emits dist/vellum.mjs + dist/showcase.coal, serves on :8000
# open http://localhost:8000/showcase/
make diff-test  # SBCL ≡ V8 gate
```
