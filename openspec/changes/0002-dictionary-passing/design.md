# 0002 — Design: dictionaries as plain records

> Ground truth gathered by loading vendored Coalton (pinned `0364869`) and
> dumping the codegen AST for the exact programs this lesson compiles. Every
> shape below is backed by a captured dump or a `file:line` into `vendor/coalton/`.

## 1. The mapping — Coalton codegen AST → JavaScript

PureScript proved the shape twenty years over: **a typeclass dictionary is a
plain record, an instance is a `const` holding one, a method is a field access,
a constrained function takes the dictionary as a leading parameter, and there is
no runtime library.** We follow it exactly. The one-to-one map:

| Coalton codegen AST | vellum JS | Note |
|---------------------|-----------|------|
| `node-abstraction` vars `(a b)` | `(a) => (b) => body` | curried (see §2) |
| `node-application` rator rands | `f(a)(b)` | curried, one arg at a time |
| `node-direct-application` | `f(a)(b)` | same convention (see §3) |
| `node-let` bindings subexpr | `(() => { const a = …; return sub; })()` | sequential; letrec is DEBT |
| `node-field` name dict | `dict.<slot>` | superclass access |
| class (`translation-unit-classes`) | curried record constructor + one accessor per method | `emit-class` |
| instance (`translate-instance`) | method-impl consts + dict-record const | `emit-instance` |
| numeric literal via `fromInt` | static dict → literal (specializer); dynamic dict → `dict.fromint(n)` | §4 |

The dictionary itself: for class `C` with superclass slots `S0…` and methods
`m0…`, the constructor is `(s0) => … => (m0) => … => ({ <key>: value, … })` and
each accessor is `mj = (dict) => dict.<key mj>`. Field keys are the mangled slot
/ method symbols; constructor, accessor, and the instance code that fills the
record all derive keys from the *same symbols* via `mangle`, so they agree by
construction rather than by convention.

Captured output for a user class with two instances dispatched polymorphically
(`test/differential` case `dict-dispatch-*`):

```js
export const class$2f$doubler = (d0) => ({ dbl: d0 });
export const dbl = (dict) => dict.dbl;
export const instance$2f$doubler$20$integer_…_dbl = (n_4) => (2n * n_4);
export const instance$2f$doubler$20$integer = class$2f$doubler(instance$2f$doubler$20$integer_…_dbl);
export const go = (dict309) => (x_1) => (dbl(dict309)(x_1) + 1n);
export const go_int  = (x_2) => go(instance$2f$doubler$20$integer)(x_2);
export const go_bool = (b_3) => go(instance$2f$doubler$20$boolean)(b_3);
```

`go` is one function; `go_int` and `go_bool` pass *different runtime dictionaries*
and get different answers (11 vs 8). The primitive specializer cannot see through
this — dispatch is on a value, not a type. That is the heart of the gate.

## 2. Calling convention: uniformly curried — a divergence, justified

0001 emitted multi-parameter arrows `(a, b) => …`, which happened to work only
because every 0001 program was a chain of single-argument abstractions. Dictionary
passing introduces genuine multi-variable abstractions (the hidden dict + the
value: `(#:DICT x-1) => …`, dumped from the polymorphic `add2`). Two consistent
choices exist: multi-arg arrows called `f(a, b)`, or curried arrows called
`f(a)(b)`. We pick **curried**, because Coalton is a curried language (partial
application is pervasive) and PureScript's shape — our stated taste reference — is
curried. This makes `node-application` and `node-direct-application` a single
rule. Existing 0001/0003 exports are unaffected (they were already nested
single-argument abstractions).

## 3. `node-direct-application` — finding

The proposal (teacher's note) asked us to verify how the saturated-call node
carries its dictionary. **Finding: in this pinned Coalton, saturated user-to-user
calls are emitted as `node-application` (general), not `node-direct-application`.**
Every dump — composition `(sq (add2 x))`, the `go` dispatch, the `use` wrapper —
produced `node-application`. The `node-direct-application` branch in `emit-node`
is therefore present and correct (same curried rule, rator is an identifier
rather than a node) but **defensive/unexercised** by the current suite. When a
later lesson surfaces it (the optimizer's `node-direct-application` path,
`ast.lisp:301`), a differential case should pin it; today it would carry its
dictionary in `rands` exactly as `node-application` does.

## 4. Numeric literals and `fromInt` — two paths

A numeric literal lowers through the `Num` method `fromInt` (design 0001 §4,
`translate-expression.lisp:619`). Which dictionary it takes decides the emission:

- **Static** (`Num Integer` resolved at compile time): the literal reaches the
  primitive specializer as a direct operand of `+`/`-`/`*` (dumped: `LIT 1` as a
  rand of a static-`+`), or a bare instance method returns it directly (dumped:
  `(define (dbl b) 7)` → `LIT 7`). Emitted as a `BigInt` literal — no `fromInt`.
- **Dynamic** (the dict is a runtime parameter): `add2`'s body is
  `+(#:DICT, fromInt(#:DICT, 2), x)`. Emitted as `fromint(dict)(2n)` against the
  materialised dictionary (§5). This is the literal "routing through `fromInt`"
  the gate asks for.

## 5. Materialising the prelude's `Num Integer` — the one runtime touch

0001's original target — the *undeclared* `(define (add2 x) (+ 2 x))` —
type-infers `Num :a => :a -> :a`, so its dictionary is a runtime parameter. To
*run* it at `Integer`, something must pass the `Num Integer` dictionary; but that
instance lives in Coalton's compiled image, not in the user's translation unit,
so there is nothing to walk. Proposal task 4 anticipated this ("instance
definitions → exported const records, **including Num Integer**").

We materialise it: `emit-node` notes a builtin symbol whenever it appears as a
bare runtime variable (never on the specializer's static fast path), and a
preamble emits the needed Num method accessors plus the `Num Integer` record —
a plain literal with the `Eq` superclass inlined at slot `SUPER-0`
(`ty-class-superclass-dict` = `((EQ :A . SUPER-0))`). All-static modules note
nothing and get no preamble (verified: the 0003 showcase emits byte-for-byte as
before). This is the lesson's single hand-written runtime fragment; it is keyed
by symbol recognition and logged in `DEBT.md` (~1y) — deriving arbitrary prelude
instances is a later, larger proposal.

## 6. Injective mangling (repays 0001's review finding)

The old scheme mapped both `-` and `_` to `_`, so `X-1` and `X_1` collided. New
scheme: letters downcased (bijective — Coalton's reader upcases every symbol, so
no two source symbols differ only in case, and exports `add2`/`sub`/`mul` stay
stable), digits kept, `-` → `_` (the common case: kebab-case + the renamer's
numeric suffixes), and **every other character** → `$<hex>$` (including literal
`_` → `$5f$`, freeing `_` to mean "was a dash", and `$` → `$24$`, reserving `$`
as a sentinel that never appears raw). Decoding is unambiguous, i.e. injective;
proven by a 21-identifier adversarial battery run inside the differential suite.

## 7. Out of scope, still guarded

`node-match`/ADTs (0005), strings, tail calls remain unemitted. `emit-node` is a
`typecase` whose fallthrough signals `unsupported` — verified: a program using
`if` (→ `node-match`) raises `unsupported: codegen node NODE-MATCH`, never wrong
code. This invariant is the differential suite's ally and is kept forever.
