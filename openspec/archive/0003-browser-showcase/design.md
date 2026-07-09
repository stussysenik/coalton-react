# Design — 0003 Browser Showcase

## 1. The emitter change is one table, not a mechanism

0001's specializer (`src/emit/js.lisp`, `specialize-application`) already does the
hard part: recognise a resolved `Num Integer` primitive instance and emit a native
JS operator. It was seeded with a single row:

```lisp
(defparameter *primitive-binops*
  (list (cons (sym "+" "COALTON/CLASSES") "+")))
```

`-` and `*` are the remaining `Num` methods that map 1:1 onto a native BigInt
operator (`5n - 3n`, `6n * 7n`). Division is deliberately *not* added: Coalton
`Integer` division is not JS `/` (which is float / truncating on BigInt would be a
semantics trap), so it stays out until it has its own reasoned lesson. Two rows:

```lisp
(cons (sym "-" "COALTON/CLASSES") "-")
(cons (sym "*" "COALTON/CLASSES") "*")
```

This does not widen the debt taken in DEBT row 4: the emitter still handles only
*monomorphic primitive instances*. Nothing here touches dictionary passing.

## 2. A discovered corner (documented, not faked)

The pinned Coalton (`vendor/coalton`) rejects the sugared multi-argument form
against a curried declared type:

```
(declare add (Integer -> Integer -> Integer))
(define (add x y) (+ x y))
;; => TC-ERROR "Function definition has 2 positional parameters
;;             but expected type 'Integer -> Integer -> Integer' takes 1"
```

This is a quirk of this commit's declare/define arity reconciliation, reproduced
against real `entry:compile` (not our frontend mirror). Rather than fight it, the
showcase writes binary functions in **explicit curried form**, which the same
Coalton accepts and which is arguably the more honest depiction of the language:

```
(define (add x) (fn (y) (+ x y)))   ;; => (x) => (y) => (x + y)
```

The emitter already handles nested `node-abstraction` (0001), so this needs no
emitter change — it falls out for free. Currying becomes a *feature* of the demo,
not a workaround hidden from view.

## 3. Two emitted artifacts, two jobs

- `dist/hello.mjs` — 0001's single-function gate output and the differential
  harness's transient scratch file (rewritten per case). Untouched.
- `dist/vellum.mjs` — the showcase module (all functions), stable, imported by the
  web app. Emitted by `make showcase` (`vellum/emit:emit-showcase`).

Both live under the git-ignored `/dist/` (build outputs, DEBT row 6 lineage). The
committed artifact is the *source* (`showcase/`, driver, harness); the `.mjs` is
regenerated. `make showcase` before `make serve`.

## 4. Differential harness: one line to support currying

The suite already treats `js-call` as an arbitrary JS expression string, so
`M.sub(10n)(4n)` is just data. The SBCL side changes from `apply` to a left fold
over the argument list, which is exactly Coalton's curried calling convention:

```lisp
(reduce (lambda (f a) (funcall f a)) (dcase-cl-args case) :initial-value fn)
```

Unary (`'(40)`) and curried (`'(10 4)`) cases then read identically. This is the
minimal change that keeps every new operator under the exact-match gate.

## 5. The web app is web standards, on purpose

The whole thesis is Coalton→JS on the open platform (axiom 2). Reaching for
Vue/React/Nuxt here would contradict it. The page is a single static `index.html`
plus one ES module (`app.mjs`) that does `import * as V from '../dist/vellum.mjs'`
— the literal emitted output, no shim. To prove there is no fakery, `app.mjs`
`fetch`es the `.mjs` text and renders it in the page: what you read is what runs.

Served over http (ES-module + fetch need an origin); `make serve` runs
`python3 -m http.server`. Verified in a real browser via chrome-devtools.
