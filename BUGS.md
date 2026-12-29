# Bugs

<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

Individual bugs that a daily search of the code found. The owner, `jmann345`,
asked for this on 2026-12-28. Finding is separate from fixing, and from looking
for patterns.

## How this works

1.  **Once a day** an agent searches one area for bugs and adds each one here.
    It fixes nothing, and it does not group them or say what they have in
    common. It takes the area that was searched least recently.
2.  **Every 3 days** the owner gets the list of new bugs, finds the patterns and
    gives the direction. The list comes without suggested patterns.
3.  **After 24 hours without an answer** the session that asked does this in the
    owner's place, writes the patterns and the decision under
    [Pattern reviews](#pattern-reviews), and starts the work by the usual
    [process](/fork/process.md).

**Don't fix an entry on its own.** Wait for the direction. If work that has
started already removes an entry, note that in the entry.

## Entries

One bug each, newest last. Numbers are never used again. Each entry has:

-   **Effect:** what goes wrong for a program.
-   **Evidence:** the program that was run and its output, or "read only".
-   **Where:** file and function.

### BUG-001: A literal converted to `const T` in a template crashes the compiler

-   **Effect:** The compiler crashes in lowering.

-   **Evidence:** The last frames are "Lowering function Convert(Core.IntLiteral
    as Core.ImplicitAs(i32))" and "Lowering call":

    ```carbon
    import Core library "io";
    fn F[template T: type](unused x: T) {
      let b: const T = 6;
      Core.Print(1);
    }
    fn Run() { F(1 as i32); }
    ```

    The same crash comes with `var`, with `(const T, T)`, with a function that
    returns `const T`, with `1.5` for `f64` and with `'a'` for `char`. With
    `const i32` for `const T`, or `T` for `const T`, the program runs.

-   **Where:** `toolchain/check/convert.cpp`, the `PerformAction` functions for
    `ConvertAction` (line 3920) and `ConvertToValueAction` (3975), and
    `PerformTemplateInitialization` (3761). They lack a step that `Convert` has
    (lines 4236 to 4293).

### BUG-002: A `const` tuple, struct, array or pointer rejects valid values

-   **Effect:** Valid programs are rejected.

-   **Evidence:** Each line is an error, "cannot implicitly convert expression
    of type ... to ...", and compiles without the outer `const`:

    ```carbon
    let v: const (i32, i32) = (4, 5);
    var s: const {.a: i32, .b: i32} = {.a = 4, .b = 5};
    var a: const array(i32, 2) = (4, 5);
    // `d` is an object of a class that extends `B`.
    let p: const (B*) = &d;
    ```

    `var c: const C = {.a = 4};` for a class `C` works. A field of type
    `const (i32, i32)` has the same error, and so has
    `let t: const type = (i32, i32);`.

-   **Where:** `toolchain/check/convert.cpp`, `PerformBuiltinConversion`: the
    branches for a tuple (line 2884), a struct (2896), an array (2916) and a
    pointer (3010).

### BUG-003: A pointer converts implicitly to a pointer to an adapter

-   **Effect:** A conversion that needs `as` for values happens silently for
    pointers, if it also adds `const` or reaches a base class.

-   **Evidence:** With `class C { var n: i32; }`, `class A { adapt C; }` and
    `var c: C`, `var p: const A* = &c;` is accepted. `var p: A* = &c;` and
    `let p: const A = c;` are errors. If `D` extends `B` and `A` adapts `B`,
    `var p: A* = &d;` is accepted for a `d` of type `D`, and `var p: A* = &b;`
    is an error for a `b` of type `B`.

-   **Where:** `toolchain/check/convert.cpp`, `PerformBuiltinConversion`, lines
    3008 to 3058.

### BUG-004: `c as C` is rejected for a `const C` variable

-   **Effect:** Code that states a conversion is rejected, and the same code
    without `as` compiles.

-   **Evidence:** With `class C { var n: i32; }`:

    ```carbon
    var c: const C = {.n = 4};
    let v: C = c;       // Accepted, `v.n` is 4.
    let w: C = c as C;  // Error: cannot convert `const C` to `C` with `as`.
    ```

    `*p as C` for a `p` of type `const C*` has the same error. If `c` is a
    `let`, or if `C` has its own `Core.Copy`, `c as C` is accepted.
    `fail_cannot_remove_const` in `toolchain/check/testdata/as/const.carbon`
    rightly expects the error for `&(reference as X)`.

-   **Where:** `toolchain/check/convert.cpp`, `CanRemoveQualifiers` (line 2505).

### BUG-005: `?` is rejected in a function or lambda inside a function

-   **Effect:** Valid programs are rejected, and the message is about something
    else.

-   **Evidence:** This gives "`?` cannot be used inside a pattern, a `case`
    guard, or a binding's type expression":

    ```carbon
    fn Find(id: i32) -> Core.Optional(i32) {
      return Core.Optional(i32).Some(id);
    }
    fn Run() {
      fn L(k: i32) -> Core.Optional(i32) {
        let v: i32 = Find(k)?;
        return Core.Optional(i32).Some(v);
      }
      L(5);
    }
    ```

    So does the same body in `let f: auto = fn (k: i32) -> ... { ... };`. It
    works for `L` at file scope and for a lambda in an `alias` at file scope.

-   **Where:** `toolchain/check/handle_question.cpp`, `CheckQuestionPreflight`,
    lines 313 to 325. It assumes that a function body is region 1.

### BUG-006: `ref` and `var` in a struct pattern reject a struct literal

-   **Effect:** Valid programs are rejected. The same bindings work in a tuple
    pattern.

-   **Evidence:** With `Make` returning an `Object` that can't be copied:

    | Pattern and literal | Result |
    | --- | --- |
    | `let {.a = ref a: i32, .b = ref b: i32} = {.a = x, .b = y};` | "cannot bind durable reference to non-reference value of type `i32`" |
    | `let {.a = var a: Object, .b = b: Object} = {.a = Make(1), .b = Make(2)};` | "cannot copy value of type `Object`" |

    A struct pattern inside a tuple pattern has the same error. With a variable
    `s` instead of the literal, `let {.a = ref a: i32} = s;` works.

-   **Where:** `toolchain/check/pattern_match.cpp`, `MatchContext::DoPreWork`
    for `StructPattern` (lines 2390 to 2410).

### BUG-007: `&c as A*` is rejected for an adapter `A` of the class of `c`

-   **Effect:** An explicit conversion between pointers to compatible types is
    an error.

-   **Evidence:** With `class C { var n: i32; }`, `class A { adapt C; }` and
    `var c: C`, `var p: A* = &c as A*;` is an error, "cannot convert
    expression".

-   **Where:** `toolchain/check/convert.cpp`, `PerformBuiltinConversion`, lines
    3008 to 3058.

## Areas searched

| Date | Area | Entries |
| ---- | ---- | ------- |
| 2026-12-28 | Lifetime and category of expressions: `convert.cpp`, `control_flow.cpp`, `pattern_match.cpp`, `scope_stack.h`, `action.cpp` and `handle_question.cpp` in `toolchain/check` | BUG-001 to BUG-007 |

## Pattern reviews

None yet. The first one is due on 2026-12-31.
