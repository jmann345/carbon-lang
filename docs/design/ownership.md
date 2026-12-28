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
-   [What a type answers](#what-a-type-answers)
-   [Not decided yet](#not-decided-yet)
-   [Where each rule comes from](#where-each-rule-comes-from)
-   [Not in 0.1](#not-in-01)

<!-- tocstop -->

## Overview

This page has the rules that every part of the 0.1 toolchain has to follow when
it decides when an object is destroyed or copied. Most of them restate
upstream's design, and [the table below](#where-each-rule-comes-from) says which
ones are the fork's own. How an object is moved, and what C++ sees of a Carbon
object, is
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
    gives them storage does not matter. There is one exception: a local `var` is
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
    -   An arm of an `if` expression and the right side of `and` and `or` have a
        scope of their own, which ends in the block that evaluated them. A
        pointer that an arm gets from a temporary dangles, where rule 3 keeps
        the object. Upstream has the same limit and a TODO for it
        (`BeginConditionalExprOperand` in `control_flow.h`). An arm that is an
        initializing expression initializes the result, outside of its scope,
        or the program is an error. The value of an arm can also refer to an
        object that outlives it, such as a variable.
    -   An expression in a pattern that can fail ends its temporaries as soon as
        it is evaluated. Its value is a type, or a constant integer or `bool`,
        and can't refer to them. (Until PR 414, they are also destroyed when
        the expression did not run.)
    -   The temporaries of the scrutinee of `match`, `if (let`, `while (let` and
        `let ... else` end before the names are bound (PR 414 repairs this).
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

Something that the toolchain cannot do yet is an error at compile time. It is
never a leak, a second destruction or a copy of the bytes.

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

## Not decided yet

Each of these gets a design of its own before the first change that needs it.
The requirements are known:

-   **Moves**, which assignment needs for an object that its bytes don't move.
    -   `Core.MaybeUnformed(T)` doesn't know if it holds an object. So a type
        that contains one can be moved only if a copy of the bytes moves a `T`.
        `Core.Optional` first needs a storage that knows its state, such as a
        `choice`.
    -   A checked generic says in its definition that it needs a move, for a `T`
        and for a type made from it, such as `Box(T)`.
    -   No program implements a move. An operation that a program calls has to
        move the whole object, always.
-   **What C++ sees.** The C++ class of a Carbon type needs a destructor, a copy
    constructor and a copy assignment, each trivial, calling Carbon, or deleted.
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
| 4 | a limit of the toolchain, upstream's too |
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
