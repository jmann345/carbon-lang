# Ownership: who destroys, copies and moves an object

<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

<!-- toc -->

## Table of contents

-   [Overview](#overview)
-   [The rules](#the-rules)
-   [Temporaries in expanded arguments](#temporaries-in-expanded-arguments)
-   [What a type answers](#what-a-type-answers)
-   [How an object moves](#how-an-object-moves)
-   [Not decided yet](#not-decided-yet)
-   [Where each rule comes from](#where-each-rule-comes-from)
-   [Not in 0.1](#not-in-01)

<!-- tocstop -->

## Overview

This page has the rules that every part of the 0.1 toolchain has to follow when
it decides when an object is destroyed or copied. Most of them restate
upstream's design, and [the table below](#where-each-rule-comes-from) says which
ones are the fork's own. [Moves on assignment](moves.md) have a separate
design. What C++ sees of a Carbon object is
[not decided yet](#not-decided-yet).

The invariant is: **each object that was initialized is destroyed exactly once,
and nothing else is destroyed.** An object in an
[unformed state](README.md#unformed-state) is the one exception: its type has to
allow that its destructor runs or does not run, and that it is assigned to.

## The rules

1.  **An object exists from the moment its initialization is complete.** From
    then on something ends its life: a field ends with the object that it is a
    part of, and a variable or a temporary ends with a scope. A part that is
    finished while the whole is not is destroyed on its own if the whole is
    never completed. Nothing else is destroyed of an object whose initialization
    did not complete or did not run on this path.

2.  **Objects that end with the same scope are destroyed in the reverse order in
    which their initialization completed.** The order in which the compiler
    gives them storage does not matter. An argument, an element of a literal or
    an operand is evaluated and converted before the next one is evaluated
    ([evaluation order](pattern_matching.md#evaluation-order)), so the separate
    objects that it made are destroyed after those that the next one made. An
    element that initializes a part of an object is no separate object: it ends
    with the whole, which is complete after its last element, or on its own if
    the whole is never completed. There is one exception: a local `var` is
    destroyed after the temporaries of its own initializer, although it was
    completed last. The parts of a completed object are destroyed in the reverse
    order of their declaration, whatever the order of their initialization.

3.  **A temporary lives until the end of its statement:** the `;` of an
    expression statement, the `)` of an `if` or `while` condition, the end of a
    `return` after its result is complete. In a `for`, those of the range live
    until the end of the loop, and those of the implied call of `HasValue` end
    after it. One that is made in the initializer of a `let` or `var`, or in the
    pattern of a `let`, `var` or `for`, lives as long as the scope of the names
    that the pattern binds. So does one that is made in the scrutinee of a
    `match`, `if (let` or `while (let`, and one in a guard that succeeds. One
    that is made in code that runs only on some paths is destroyed only if that
    code ran.

4.  **In the 0.1 toolchain, some temporaries end earlier.** These are limits and
    not the goal.
    -   Ordinary function bodies and checked generics can keep the
        temporaries of an `if` arm or a short-circuit operand until the
        boundary in rule 3. The checker still ends some cleanups in the
        operand itself, including in lambda bodies and captured regions.
        It can also lose a delayed cleanup in a pack expansion.
        [Upstream's TODO](https://github.com/carbon-language/carbon-lang/blob/e8faa20ae27258cc58717bd617a92c38bc589132/toolchain/check/handle_if_expr.cpp#L26-L30)
        says to run a cleanup only if its arm ran.

        The checker converts each arm to a value. When the value is passed
        indirectly and could refer to an arm's temporary, the checker can
        reject the expression. When the value is passed by copy, the
        checker can lose the original object and omit its destructor. This
        is a bug. For example, initializing a variable from the selected
        value can call `Copy` and destroy the copy alone. A value can also
        refer to an object that outlives the arm, such as a named variable.

    -   An expression in a pattern that can fail ends its temporaries as soon as
        it is evaluated. Its value is a type, or a constant integer or `bool`,
        and can't refer to them.

    Rule 3 sets the lifetime boundary for conditional expressions. A
    temporary belongs to the evaluation that made it. For example, in
    `Read(if b then Make() else x)`, if the first arm makes a temporary,
    it must still be alive during `Read`. Taking the other arm adds no
    destructor for the existing variable `x`. If a future implementation
    lets an arm initialize the destination directly, only the destination
    will own that result.

    The checker keeps the cleanups of an arm separate until the paths
    meet. For each object that must outlive the arm it saves the address of
    the object and whether the object is live. It saves these in storage
    available on every path. Each evaluation starts with the live flags
    clear. Only the path that finished initialization can set a flag, and
    only a cleanup that sees the flag set can use the address. Neither the
    address nor the flag runs a user operation. No object moves for this.

    At the join the cleanups keep their places in the order of rule 2.
    An inner arm keeps its own condition even when the outer arm completes.
    On an exit before the join, the path that exits destroys the objects it
    has completed. No other path inherits those cleanups. In a loop these
    rules apply to each evaluation. In particular, the objects of the range
    survive a `continue` and those of the body do not.

5.  **Assignment replaces an object.** It initializes a temporary from the right
    side, destroys the old value, and puts the new one into its place. The
    result must be as if it did that; a type can provide `Core.AssignWith`
    instead.

6.  **An initializing expression initializes a `var` parameter, a by-value
    parameter of C++ or a returned object directly, without a copy.** Any other
    argument for these is copied, and that is an error if its type has no copy.
    An ordinary Carbon parameter is a value binding: it refers to the argument
    and needs no copy. Who destroys a C++ parameter is what the C++ ABI says for
    its class. On Linux that is the caller, but the function itself for a class
    with `[[clang::trivial_abi]]`, as `std::unique_ptr` is in this toolchain
    (Clang's `isParamDestroyedInCallee()`).

7.  **A `choice` owns the payload of its current alternative.** Destroying or
    copying it does that to this payload and to no other.

    To complete a concrete `choice` type, the compiler requires `Core.Copy`
    and `Core.Destroy` for every parameter of every alternative. A generic
    declaration can defer this check until the parameter types are known.
    For example, given `choice Opt(T: type) { Some(value: T), None }`, even
    `Opt(A).None` is an error if `A` has no copy. A custom copy of `Opt(A)`
    cannot supply the copy of a borrowed `A` that `Some` needs.

    C++ interop checks the same requirements before forming a `choice` for
    a call that catches exceptions or for a C++ sum type. Exporting a
    `choice` to C++ as bytes additionally requires every payload type to be
    trivially copyable and trivially destructible.

    The 0.1 toolchain also requires that each payload can move by copying
    its bytes. This is a temporary restriction on which types it accepts.
    The [move design](moves.md) requires proof of a move when replacing a
    live object. Constructing a payload in its final storage needs no move.

Something that the toolchain cannot do yet is an error at compile time. It is
never a leak, a second destruction or a copy of the bytes.

## Temporaries in expanded arguments

[Pack expansion](variadics.md#execution-semantics) repeats the body once
per element. In `... Use(Make(each n));` each iteration is a statement.
In `...and` and `...or` each implied assignment ends its own temporaries.
In `Use(... Read(Make(each n)));` there is one call to `Use`, even when
`n` is empty. Rule 3 keeps the temporaries made by `Make` alive through
that call. In `let r: i32 = Sum(... Read(Make(each n)));` they live until
the scope of `r` ends, including on an early return. The same applies to
a `var` initializer, with the destruction order in rule 2.

Suppose `Make(n)` makes an object numbered `n` and `Wrap` reads it and
returns a new object numbered `n + 100`. Both `Read` and `Sum` return
integers. All parameters are ordinary value bindings.

```carbon
fn Report(... each n: i32) {
  Pair(Sum(... Read(Wrap(Make(each n)))),
       Sum(... Read(Wrap(Make(each n + 10)))));
}
```

In `Report(1, 2)` the objects finish initialization in the order
`1, 101, 2, 102, 11, 111, 12, 112`. Both calls of `Sum` and the call of
`Pair` finish before any of those objects die. At the semicolon rule 2
destroys them in the order `112, 12, 111, 11, 102, 2, 101, 1`. A second
call `Report(3, 4)` uses the same specialization with new objects.

**Fork proposal for 0.1.** Start with expanded arguments of one element
type in calls the checker can resolve at the definition. The body is a
single straight-line block with no exit to cleanup partway through. For a
given specialization all iterations have the same cleanup operations.

-   Record one cleanup for each expansion at its position among the
    enclosing operands. Transfer the element cleanups into this entry,
    removing their separate registrations. A result can be materialized
    after a later argument was checked. Order the objects by when their
    initialization completed. A borrow adds no owner. A part of a
    completed object ends with the whole.
-   Keep the operations to produce the element separate from the operations
    to destroy its temporaries. As each element finishes, save the typed
    addresses of its live objects before lowering discards that iteration's
    locals. Keep the objects in their original storage. Each evaluation of
    each expansion has its own slots indexed by element and object. A
    called function owns its own temporaries, including when its definition
    appears inside an expansion.
-   When an action is delayed, determine the objects it makes while
    specializing the body. It can make zero, one or several. Form the
    address saves and the corresponding cleanup operations while that
    action's results are available. The next index can replace the
    compiler's record of the action. Each cleanup must still use the
    addresses saved for its own expansion and index. Preserve the position
    of each object among the ordinary operations in the same element.
-   If an `if` arm or a short-circuit operand contains the expansion, make
    its slots available before the outermost split in the same function.
    Clear its live flag there on each evaluation. The straight-line body
    permits one flag per expansion. Set it only after the last element of
    a nonempty expansion. Completing an outer arm leaves the flags of
    skipped inner expansions clear.
-   At the boundary in rule 3, visit the indices in reverse order and
    destroy each element's objects in reverse order of completion. Test
    the flag before reading any guarded address. On an exit after the
    expansion but before the join, the exiting path does this once. An
    empty or skipped expansion has nothing to destroy. No user operation
    runs on a slot. Cleanup never repeats a condition, call or conversion
    that produced an element.

First implement unconditional expansions with known cleanups in ordinary
and checked generic functions. Then cover a conditional enclosing the
expansion. Finally add delayed actions with the same operations at every
index, checking two specializations that create different numbers of
objects. Each step needs the complete lifetime, including an enclosing
binding, before relaxing the corresponding restriction.

Keep the existing restrictions on template-dependent calls with expanded
arguments, nested expansions and separate pack conversions that need a
cleanup. Control flow inside the expansion body stays out of scope. An
exit or unwind partway through would require tracking the completed
prefix of the current element as well as all preceding elements.

## What a type answers

These questions have one answer for each concrete type, and each part of the
compiler asks for it instead of having a list of the types that it supports:

-   **How is it destroyed?** As `Core.Destroy` says: the destructor of the type,
    then the parts in reverse order of their declaration. There is nothing to do
    if no part has a destructor.
-   **How is it copied?** A tuple, struct, array or `choice` is copied part by
    part, if each part can be copied. A class or an adapter is copied only by
    the `Core.Copy` that impl lookup finds. For `extend adapt` it also looks at
    the adapted type; for a plain `adapt` it does not.

Copying the bytes is never an answer of its own. It is how the compiler carries
out a copy when the result is the same.

## How an object moves

For the [move in an assignment](moves.md), the compiler transfers the whole
new value into place. A field moves as a complete object. A base preserves
the dynamic type of its enclosing object. A checked generic needs proof
of `Core.Movable` for the destination type in its definition. A program
cannot implement a move.

## Not decided yet

Before changing what C++ sees of a Carbon type, give it a design of its own.
The C++ class needs a destructor, a copy constructor and a copy assignment,
each trivial, calling Carbon, or deleted.

-   A copy is trivial only if every part, a C++ one too, is trivially
    copyable. This does not need `Core.Copy`, so that `std::atomic` accepts
    a plain class.
-   Copy assignment follows rule 5.
-   C++ destroys the source of a move, and Carbon would not.

## Where each rule comes from

| Rule | Source |
| --- | --- |
| 1 | upstream: [object destruction](values.md#object-destruction) |
| 2 | upstream for [fields](classes.md); the fork for temporaries (F-046, F-064 in the [decision log](/fork/decision-log.md)) |
| 3 | upstream's leads, informally, for statements, conditions and declarations ([#7513](https://github.com/carbon-language/carbon-lang/pull/7513)); the fork for patterns and conditional code |
| 4 | implementation limits of the fork |
| 5 | upstream's leads ([#686](https://github.com/carbon-language/carbon-lang/issues/686)), described in [assignment](assignment.md#tuples-structs-choice-types-and-data-classes); upstream has no design page for it yet ([#2489](https://github.com/carbon-language/carbon-lang/issues/2489)) |
| 6 | upstream: [initializing expressions](values.md#initializing-expressions) and [value bindings](values.md#value-expressions); the C++ ABI |
| 7 | the fork |

When upstream decides one of the fork's rules, adopt its decision and change
this page.

## Not in 0.1

-   A move that a program can write, such as `~x`.
-   Unformed objects beyond what the toolchain has. Upstream is changing them in
    [#7640](https://github.com/carbon-language/carbon-lang/pull/7640).
-   Checks of lifetimes at compile time
    ([memory safety model](safety/README.md#carbons-memory-safety-model)).
