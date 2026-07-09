# 0002 — Verification

**Gate: `make diff-test` → exit 0, `ALL PASS`.** SBCL(Coalton) ≡ V8(emitted),
exact string match, on every case. Coalton pinned at `0364869`; Node v23.

## Differential suite (captured)

```
mangling injectivity
--------------------
PASS: 21 identifiers, 21 distinct mangles

vellum differential suite v0
============================
[PASS] add2-integer            SBCL => "42"  V8 => "42"
[PASS] composition             SBCL => "49"  V8 => "49"
[PASS] let-body                SBCL => "25"  V8 => "25"
[PASS] dict-dispatch-integer   SBCL => "11"  V8 => "11"
[PASS] dict-dispatch-boolean   SBCL => "8"   V8 => "8"
[PASS] poly-add2-via-use       SBCL => "42"  V8 => "42"
[PASS] sub-integer             SBCL => "6"   V8 => "6"
[PASS] mul-integer             SBCL => "42"  V8 => "42"
----------------------------
ALL PASS
```

Exit status 0.

## Acceptance criteria

- [x] `make diff-test` exits 0, `ALL PASS`, including the new families:
      composition, let, **two-instance polymorphic dispatch** (Integer 11 /
      Boolean 8 from one `go`), and a literal routed through `fromInt`
      (poly-add2). Output captured above.
- [x] The undeclared polymorphic `add2` from 0001's proposal compiles and runs
      identically on both targets (`poly-add2-via-use` → 42 / 42).
- [x] Emitted JS is dependency-free ES modules, no `eval`, readable (PureScript
      taste); `node --check` clean — verified on the poly, dict, composition, and
      let modules.
- [x] `emit-node` still signals `unsupported` outside scope — verified: an `if`
      (→ `node-match`) raises `unsupported: codegen node NODE-MATCH`.
- [x] Mangling injectivity demonstrated in the run (21/21 distinct).
- [x] Shortcuts recorded in `DEBT.md` (hand-written builtin dicts ~1y;
      sequential `let` ~1.5y); commits atomic (five: mangling, application+let,
      dictionaries, builtins, docs).
- [x] On green: `DEBT.md` row 4 (monomorphic-only emitter) struck with a pointer
      to this proposal.

## Emitted artifact — the polymorphic add2, running

```js
// preamble (materialised on demand)
const fromint = (dict) => dict.fromint;
const $2b$ = (dict) => dict.$2b$;
const instance$2f$cls$3a$num$20$integer = { super_0: { $3d$$3d$: (a) => (b) => (a === b) },
  $2b$: (a) => (b) => (a + b), _: (a) => (b) => (a - b),
  $2a$: (a) => (b) => (a * b), fromint: (a) => a };
// the lesson
export const add2 = (dict295) => (x_1) => $2b$(dict295)(fromint(dict295)(2n))(x_1);
export const useadd2 = (x_2) => add2(instance$2f$cls$3a$num$20$integer)(x_2);
```

`useadd2(40n)` → `42n`, matching SBCL's `(add2 40)` → `42`. The boundary 0001
could not cross — one function calling another, general application, `let`, and
real typeclass dictionary passing — is crossed, with the dual-target gate green.
