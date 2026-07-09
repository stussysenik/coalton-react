# 0001 — Design: the compiler seam

> Ground truth gathered by loading vendored Coalton (pinned `0364869`) and
> compiling `(define (add2 x) (+ 2 x))`. Every claim below is backed by a
> `file:line` reference into `vendor/coalton/` or by captured compiler output.

## 1. The pipeline

Coalton compiles a program in these stages. The entry that drives them is
`entry:entry-point` (`src/entry.lisp:28`).

| Stage | What it does | Where |
|-------|--------------|-------|
| Read/parse | source text → **parser AST** (untyped) | `parser:read-program` `src/parser/toplevel.lisp:547` |
| Macroexpand | Coalton-level macros expand here, in Lisp, at build time | within parse/`src/entry.lisp` |
| Rename | α-rename variables to unique symbols (`x` → `x-1`) | `parser:rename-variables` `src/parser/renamer.lisp` |
| Control flow | resolve `return`/`for`/etc. | `tc:resolve-control-flow` `src/entry.lisp:37-40` |
| Typecheck | HM inference + typeclass resolution → **typechecker AST** (typed) | `tc:toplevel-define…` `src/entry.lisp:42-73` |
| **Codegen** | typechecker AST → **codegen AST** → target code | `codegen:compile-translation-unit` `src/entry.lisp:115` |

There are **two AST systems** (documented at `src/codegen/ast.lisp:191`):
the *parser AST* (untyped) and the *codegen AST* (typed). The codegen AST is the
one a backend consumes.

## 2. The typed IR (codegen AST) — our render target

Defined in `src/codegen/ast.lisp`. Every node is a `defstruct (:include node)`
and carries a `type` slot of `tc:ty` (`ast.lisp:203`) — the IR is **fully
typed**, which is exactly what a typed second backend needs.

The nodes the spike touches:

- `node-abstraction` (`ast.lisp:311`) — `vars` + `subexpr`; a lambda.
- `node-application` (`ast.lisp:292`) — `rator` + `rands`.
- `node-direct-application` (`ast.lisp:301`) — saturated call of a known function.
- `node-variable` (`ast.lisp:256`) — an identifier.
- `node-literal` (`ast.lisp:252`) — a literal value.

Nodes the full language needs (deferred, but the seam already exposes them):
`node-let` (`:317`), `node-match` (`:368`), `node-field` (`:472`, superclass
access on a dictionary), plus `node-seq`, `node-for`, `node-catch`, … .

## 3. Where a second backend attaches

Coalton's Common Lisp backend is `codegen:compile-translation-unit`
(`src/codegen/program.lisp:171`). It receives a **typechecked translation unit**
and, per definition, calls `translate-toplevel` (`translate-expression.lisp:438`)
to get a codegen-AST node, then lowers that node to Common Lisp via
`codegen-expression`.

**The JS backend attaches at the identical point.** `src/emit/frontend.lisp`
mirrors `entry-point` up to the translation unit, then — instead of
`compile-translation-unit` — walks the same `translate-toplevel` nodes and emits
JavaScript (`src/emit/js.lisp`). Diagram:

```
parser AST ──typecheck──► translation unit ──translate-toplevel──► codegen AST
                                                                       │
                                     ┌─────────────────────────────────┤
                                     ▼                                  ▼
                        codegen-expression (Coalton)          emit-node (vellum)
                              → Common Lisp                       → JavaScript
```

Two public introspection seams made this mappable from outside — the Kay test,
already satisfied by Coalton itself:

- `program:*codegen-hook*` (`src/codegen/program.lisp:42`, fired at `:146`):
  emits `:AST name type value` for every toplevel after typechecking. Used
  during exploration to read the typechecker AST without patching anything.
- `entry:codegen` (`src/entry.lisp:253`): returns the emitted **Common Lisp**
  for any source string — the reference backend's output, our differential oracle.

## 4. Typeclass instances at codegen time = dictionary passing

This is the load-bearing finding, and the reason the spike is scoped to a
monomorphic function. Compiling the **bare, polymorphic** form:

```lisp
(define (add2 x) (+ 2 x))            ; inferred: Num :a => :a -> :a
```

`entry:codegen` emits (reference CL backend):

```lisp
(defun add2 (dict294 x-1)                       ; hidden Num dictionary parameter
  (+ dict294 (fromint dict294 2) x-1))          ; 2 => (fromInt dict 2)
;; ftype: (function (coalton/classes::class/num t) (values t &optional))
```

So a typeclass constraint becomes a **hidden dictionary argument**, and each
method call (`+`, `fromInt`) takes that dictionary as its first operand. The
machinery: `resolve-instance:resolve-static-dict` (`resolve-instance.lisp:60`)
and `apply-dicts` (used at `translate-expression.lisp:181,199`); numeric literals
are lowered through `fromInt` at `translate-expression.lisp:619`; superclass
access is `node-field` (`ast.lisp:472`).

Emitting general dictionary passing to JS is **proposal 0002+** (see
`openspec/DEBT.md`). The spike sidesteps it by monomorphizing.

### Why the monomorphic form is dictionary-free

Adding the type declaration the constitution's "typed everything" axiom favors:

```lisp
(declare add2 (Integer -> Integer))
(define (add2 x) (+ 2 x))
```

The codegen AST for the body (captured via `translate-toplevel`) is:

```
application  rator = COALTON/CLASSES:+
             rands = [ VAR  INSTANCE/CLS:NUM INTEGER   ; a *statically resolved* global dict
                       LIT  2
                       VAR  X-1 ]
```

The dictionary is now a **concrete global instance reference**, not a runtime
parameter. `emit-node`'s specializer (`src/emit/js.lisp`) recognizes this exact
primitive instance and emits a native JS operator — precisely what Coalton's own
CL backend does via `specializer:apply-specializations`
(`src/codegen/specializer.lisp:19`), which turns the same call into inlined
native arithmetic. Result: `export const add2 = (x_1) => (2n + x_1);` — no
dictionaries, no runtime, `Integer` → `BigInt`.

## 5. Patterns and ADTs (mapped, not yet emitted)

Out of scope for 0001, but located for 0002+:

- Pattern matching lowers via `codegen-pattern` (`src/codegen/codegen-pattern.lisp:16`)
  and `codegen-match` (`src/codegen/codegen-match.lisp:274`), which build
  jump-tables/branches over `node-match`.
- ADT constructors compile to Lisp `defun`s/structs at
  `codegen-type-definition:codegen-type-definition` (`src/codegen/codegen-type-definition.lisp:28`,
  constructor forms at `:51` and `struct-or-class.lisp:147`). The JS analogue
  (tagged objects + constructor functions, PureScript-style) is 0002+ work.

## 6. Open questions (for the teacher)

1. **The literal example needs a declaration.** The proposal's `(define (add2 x)
   (+ 2 x))` is polymorphic and therefore dictionary-bearing. The spike keeps the
   body verbatim but adds `(declare add2 (Integer -> Integer))` to stay
   dictionary-free and in-scope. Ratify, or redefine 0001's target as the
   polymorphic form (which pulls a minimal dictionary runtime forward into 0001)?
2. **Vendoring vs. pinned fetch.** `vendor/coalton/` is git-ignored and fetched
   at the exact pinned commit by `scripts/setup.sh` (the pin is the single source
   of truth), rather than committed into the tree. This honors the *pin +
   deliberate-upgrade* intent of `AGENTS.md` while keeping the kernel small
   (axiom 1). If literal in-tree vendoring is required, switch to a submodule.
3. **Numeric semantics.** `Integer` → `BigInt` is exact; the rest of Coalton's
   numeric tower (`F32/F64`, fixed-width, ratios) is unmodeled in JS. Tracked in
   `DEBT.md` (the pre-existing `~3y` numerics entry).

## 7. Artifacts this proposal produced

- `src/emit/frontend.lisp` — the seam (frontend mirror → codegen AST).
- `src/emit/js.lisp` — codegen AST → JavaScript walker + primitive specializer.
- `src/emit/driver.lisp` — emits `dist/hello.mjs`.
- `test/differential/harness.lisp` — the differential suite (SBCL ≡ V8).
- `Makefile` / `scripts/` — `make setup | emit-hello | diff-test`.
