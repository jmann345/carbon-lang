# Bugs

<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

What a daily search of the code found. The owner, `jmann345`, asked for this on
2026-12-28: finding is separate from fixing, so that patterns show which would
be missed if each bug was solved on its own.

## How this works

1.  **Once a day** an agent searches one area for bad patterns and adds what it
    finds here. It fixes nothing. It takes the area that was searched least
    recently.
2.  **Every 3 days** the entries are read together. The result is a short list
    of patterns, each with its entries, the structural cause that they suggest,
    and what to change. The owner is asked for direction before anything starts.
3.  **After 24 hours without an answer** the session that asked decides, writes
    the decision under [Pattern reviews](#pattern-reviews), and starts the work
    by the usual [process](/fork/process.md).

**Don't fix an entry on its own.** Wait for the pattern review. If work that has
started already removes an entry, note that in the entry.

A cause that explains three or more failing programs also goes into
[causes.toml](/fork/causes.toml), as before.

## Entries

Newest last. Numbers are never used again. Each entry has:

-   **Where:** file and function.
-   **Pattern:** what is bad about the code, in general terms.
-   **Effect:** what goes wrong for a program, or "none known".
-   **Evidence:** the program that was run and its output, or "read only".
-   **Like:** other entries or places with the same pattern.

### BUG-001: The steps of `Convert` are repeated by hand for delayed actions

-   **Where:** `toolchain/check/convert.cpp`, the `PerformAction` functions
    for `ConvertAction` (line 3920) and `ConvertToValueAction` (3975), and
    `PerformTemplateInitialization` (3761), against `Convert` (4065).

-   **Pattern:** One operation has a full version for ordinary code and shorter
    copies for templates, kept in step by hand ("As in `Convert`"). A step that
    is added to the full version is missing in the copies. Here it is the
    conversion to `const T` at the caller (lines 4236 to 4293), which keeps a
    literal a constant.

-   **Effect:** The compiler crashes in lowering when a template converts a
    literal to `const T`.

-   **Evidence:** This crashes, and the last frames are "Lowering function
    Convert(Core.IntLiteral as Core.ImplicitAs(i32))" and "Lowering call":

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

-   **Like:** The cause `literals-through-calls` is why the lost step ends in a
    crash. `PerformUserDefinedConversion` (line 3301) has the opposite
    direction, from `const`, as a special case for `IntLiteral` only. The copies
    also lack the check for a complete type of `Convert`, with no known effect.

### BUG-002: Each builtin conversion decides for itself if `const` matters

-   **Where:** `toolchain/check/convert.cpp`, `PerformBuiltinConversion`: the
    branches for a tuple (line 2884), a struct (2896), an array (2916) and a
    pointer (3010) test the target type as written. Only the branch for a class
    (2985) removes the qualifiers first.

-   **Pattern:** One rule, that `const T` accepts what `T` accepts, is left to
    each branch of a long function, and most of them omit it. The TODO at line
    2983 says that most conversions should look at the unqualified target.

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

    `var c: const C = {.a = 4};` for a class `C` works. So does
    `(4 as i32, 5 as i32)` for the tuple, because the types then differ only in
    `const`. A field of type `const (i32, i32)` has the same error.

-   **Like:** The branches for a pack (line 2925) and for a facet type also test
    the type as written. `let t: const type = (i32, i32);` is an error.

### BUG-003: A pointer conversion looks through adapters without `as`

-   **Where:** `toolchain/check/convert.cpp`, `PerformBuiltinConversion`, lines
    3008 to 3058. The rule for values is at line 2722.

-   **Pattern:** The same question, whether two types are compatible, has two
    answers. For values, adapters count only with `as`. For pointers they always
    count, and whether the conversion then happens depends on whether something
    else changes too: a qualifier, or a step to a base class. If nothing else
    changes, the function returns the pointer as it was, and the caller reports
    an error.

-   **Effect:** A pointer converts implicitly to a pointer to an unrelated
    adapter, but only if `const` is added or a base class is reached. The
    explicit `&c as A*`, which changes nothing else, is rejected.

-   **Evidence:** With `class C { var n: i32; }`, `class A { adapt C; }` and
    `var c: C`:

    | Code | Result |
    | --- | --- |
    | `var p: const A* = &c;` | accepted |
    | `var p: A* = &c;` | error |
    | `var p: A* = &c as A*;` | error |
    | `let p: const A = c;` | error |

    If `D` extends `B` and `A` adapts `B`, `var p: A* = &d;` is accepted for a
    `d` of type `D`, and `var p: A* = &b;` is an error for a `b` of type `B`.
    An `M*` also converts to `const E*` in a call, where `M` and `E` are two
    adapters of one class. The call with `E*` is an error.

-   **Like:** BUG-002, for conditions that differ between the branches of the
    same function.

### BUG-004: `as` rejects a conversion that is implicit

-   **Where:** `toolchain/check/convert.cpp`, `CanRemoveQualifiers` (line 2505),
    with `IsValidExprCategoryForConversionTarget` (2421).

-   **Pattern:** A rule about types is decided from the category that the result
    might have. An `as` keeps the category of its operand, so `const` can't be
    removed from a reference, even where only the value is used. What the result
    is used for isn't known yet at that point.

-   **Effect:** Code that states a conversion is rejected, and the same code
    without `as` compiles.

-   **Evidence:** With `class C { var n: i32; }`:

    ```carbon
    var c: const C = {.n = 4};
    let v: C = c;       // Accepted, `v.n` is 4.
    let w: C = c as C;  // Error: cannot convert `const C` to `C` with `as`.
    ```

    `*p as C` for a `p` of type `const C*` has the same error. If `c` is a
    `let`, or if `C` has its own `Core.Copy`, `c as C` is accepted. `c as i32`
    for a `var c: const i32` is accepted too.

-   **Like:** `fail_cannot_remove_const` in
    `toolchain/check/testdata/as/const.carbon` expects the error for
    `&(reference as X)`, where it is right. A repair has to keep that.

### BUG-005: `?` finds its function by counting regions

-   **Where:** `toolchain/check/handle_question.cpp`, `CheckQuestionPreflight`,
    lines 313 to 325.

-   **Pattern:** Stacks in `Context` are read without regard to the function
    that pushed the entries. The code assumes that a function body is region 1,
    so everything deeper is a pattern. The body of a nested function or a lambda
    is deeper too, because `StartFunctionDefinition` (`function.cpp`, line 968)
    pushes a region on top of those of the function around it.

-   **Effect:** `?` can't be used in a lambda or a function that is inside a
    function, and the message is about something else.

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

-   **Like:** The same function reads `match_case_stack().back()` and
    `pack_expansion_stack().back()` without a check of the function, so a repair
    of the depth alone leaves a lambda in a `case` guard rejected (read only).
    `action.cpp` (lines 484 and 564) and `control_flow.cpp` (483) read the pack
    stack the same way (read only). `break` and `continue` do it right:
    `handle_loop_statement.cpp` compares `return_scope_decl_id`.

### BUG-006: Tuple and struct patterns take a literal apart in different ways

-   **Where:** `toolchain/check/pattern_match.cpp`, `MatchContext::DoPreWork`
    for `TuplePattern` (lines 2001 to 2018) and for `StructPattern` (2390 to
    2410).

-   **Pattern:** Two copies of one rule, of which only one was completed. A
    tuple pattern gives each element of a tuple literal to its subpattern. A
    struct pattern converts the whole literal to a value first, and so loses the
    category of each field. The TODO at line 2397 describes the workaround.

-   **Effect:** `ref` and `var` in a struct pattern are rejected for a struct
    literal, although they work in a tuple pattern.

-   **Evidence:** With `Make` returning an `Object` that can't be copied:

    | Pattern and literal | Result |
    | --- | --- |
    | `let (ref a: i32, ref b: i32) = (x, y);` | `a = 5` changes `x` |
    | `let {.a = ref a: i32, .b = ref b: i32} = {.a = x, .b = y};` | "cannot bind durable reference to non-reference value of type `i32`" |
    | `let (var a: Object, b: Object) = (Make(1), Make(2));` | works, each object is destroyed once |
    | `let {.a = var a: Object, .b = b: Object} = {.a = Make(1), .b = Make(2)};` | "cannot copy value of type `Object`" |

    A struct pattern inside a tuple pattern has the same error. With a variable
    `s` instead of the literal, `let {.a = ref a: i32} = s;` works.

-   **Like:** `DoMatchCaseTuplePreWork` (line 2093) and
    `DoMatchCaseStructPreWork` (2189) are two such copies for `match` (read
    only).

## Areas searched

| Date | Area | Entries |
| ---- | ---- | ------- |
| 2026-12-28 | Lifetime and category of expressions: `convert.cpp`, `control_flow.cpp`, `pattern_match.cpp`, `scope_stack.h`, `action.cpp` and `handle_question.cpp` in `toolchain/check` | BUG-001 to BUG-006 |

## Pattern reviews

None yet. The first one is due on 2026-12-31.
