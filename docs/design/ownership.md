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
    -   [In a generic](#in-a-generic)
    -   [In C++](#in-c)
-   [Where each rule comes from](#where-each-rule-comes-from)
-   [Not in 0.1](#not-in-01)

<!-- tocstop -->

## Overview

This page has the rules that every part of the 0.1 toolchain uses to decide when
an object is destroyed, copied or moved. Most of them restate upstream's design,
and [the table below](#where-each-rule-comes-from) says which ones are the
fork's own.

The invariant is: **each object that was initialized is destroyed exactly once,
and nothing else is destroyed.** An object in an
[unformed state](README.md#unformed-state) is the one exception: its type has to
allow that its destructor runs or does not run, and that it is assigned to.

## The rules

1.  **An object exists from the moment its initialization is complete.** From
    then on something ends its life: a field ends with the object that it is a
    part of, and a variable or a temporary ends with a scope. An object whose
    initialization did not complete, or did not run on this path, is not
    destroyed.
2.  **Objects that end with the same scope are destroyed in the reverse order in
    which their initialization completed.** The order in which the compiler
    gives them storage does not matter. There is one exception: a local `var` is
    destroyed after the temporaries of its own initializer, although it was
    completed last.
3.  **A temporary lives until the end of its statement:** the `;` of an
    expression statement, the `)` of an `if` or `while` condition. One that is
    made in the initializer of a `let` or `var` lives as long as the scope of
    that declaration. One that is made in the scrutinee of a `match`, `if (let`
    or `while (let` lives as long as the names that the pattern binds.
4.  **Code that runs only on some paths has a scope of its own for its
    temporaries.** This is the case for an arm of an `if` expression, the right
    side of `and` and `or`, and an expression in a pattern. The scope ends in
    the block that evaluated the code, so no other path sees its objects.
5.  **Assignment replaces an object.** It initializes a temporary from the right
    side, destroys the old value, and moves the temporary into its place. The
    result must be as if it did that; a type can provide `Core.AssignWith`
    instead.
6.  **A move initializes an object from another one of the same type and ends
    the life of the source.** It always moves the whole object, and nothing else
    destroys the source afterwards. The compiler uses it only for a source that
    no code can name any more. A part that is a C++ class that Clang does not
    call trivially relocatable is moved with its C++ move constructor and the
    destructor of the source part; the other parts are moved by their bytes.
7.  **An initializing expression initializes a `var` parameter, a by-value
    parameter of C++ or a returned object directly, without a copy.** Any other
    argument for these is copied, and that is an error if its type has no copy.
    An ordinary Carbon parameter is a value binding: it refers to the argument
    and needs no copy. Who destroys a C++ parameter is what the C++ ABI says: on
    Linux, the caller.
8.  **A `choice` owns the payload of its current alternative.** Destroying,
    copying or moving it does that to this payload and to no other.

## What a type answers

Three questions have one answer for each concrete type, and each part of the
compiler asks for it instead of having a list of the types that it supports:

| Question             | Answer                                                                                                                                                                                                                                   |
| -------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| How is it destroyed? | As `Core.Destroy` says: the destructor of the type, then the parts in reverse order. Nothing to do if no part has a destructor.                                                                                                          |
| How is it copied?    | A tuple, struct, array or `choice`: part by part, if each part can be copied. A class or an adapter: only by the `Core.Copy` that impl lookup finds. For `extend adapt` it also looks at the adapted type; for a plain `adapt` it does not. |
| How is it moved?     | By rule 6, for every type whose parts can be moved. Only a C++ class without a usable move or copy constructor cannot, nor can anything that has it as a part.                                                                           |

Copying the bytes is never an answer of its own. It is how the compiler carries
out a copy or a move when the result is the same.

### In a generic

A checked generic states what it needs, and its definition is checked once. For
a move there is a constraint `Core.Movable`. The compiler decides which types
satisfy it, and a program can name it but not implement it. An assignment to an
object of type `T` needs `T: Core.Movable & Core.Destroy`, or a `Core.Assign`:

```carbon
fn Reset[T: Factory & Core.Movable & Core.Destroy](ref x: T) {
  x = T.(Factory.Make)(5);
}
```

### In C++

The C++ class of a Carbon type has these members:

-   A destructor that does what `Core.Destroy` does, or a trivial one if there
    is nothing to do.
-   A trivial copy constructor if the bytes are a correct copy: nothing has a
    destructor, and no part has a `Core.Copy` that a program wrote. This also
    holds for a class without `Core.Copy`, so that C++ can use a plain class in
    `std::atomic`. Carbon itself still does not copy such a class.
-   Otherwise, a copy constructor that calls `Core.Copy`, or a deleted one if
    the type has none.
-   No move constructor. C++ destroys the source of a move, and a Carbon move
    leaves nothing to destroy. So `std::move` on such an object copies it.

Something that the toolchain cannot do yet is an error at compile time. It is
never a leak, a second destruction or a copy of the bytes.

## Where each rule comes from

| Rule | Source |
| --- | --- |
| 1 | upstream: [object destruction](values.md#object-destruction) |
| 2 | upstream for [fields](classes.md); the fork for temporaries (F-046, F-064 in the [decision log](/fork/decision-log.md)) |
| 3 | upstream's leads, informally, for statements, conditions and declarations ([#7513](https://github.com/carbon-language/carbon-lang/pull/7513)); the fork for patterns |
| 4 | the fork; it follows from rule 1 |
| 5 | upstream's leads ([#686](https://github.com/carbon-language/carbon-lang/issues/686)), described in [assignment](assignment.md#tuples-structs-choice-types-and-data-classes); upstream has no design page for it yet ([#2489](https://github.com/carbon-language/carbon-lang/issues/2489)) |
| 6 | the fork. Upstream calls its [move](README.md#move) provisional. |
| 7 | upstream: [initializing expressions](values.md#initializing-expressions) and [value bindings](values.md#value-expressions); the C++ ABI |
| 8 | the fork |
| Generics | the fork, from upstream's rule that a [checked generic](generics/goals.md) is checked at its definition |
| C++ | the fork (F-057) |

When upstream decides one of the fork's rules, adopt its decision and change
this page.

## Not in 0.1

-   A move that a program can write, such as `~x`.
-   Unformed objects beyond what the toolchain has. Upstream is changing them in
    [#7640](https://github.com/carbon-language/carbon-lang/pull/7640).
-   Checks of lifetimes at compile time
    ([memory safety model](safety/README.md#carbons-memory-safety-model)).
