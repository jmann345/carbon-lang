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
-   [Where each rule comes from](#where-each-rule-comes-from)
-   [Not in 0.1](#not-in-01)

<!-- tocstop -->

## Overview

This page has the rules that every part of the 0.1 toolchain uses to decide when
an object is destroyed, copied or moved. It adds little to upstream's design:
most rules restate it, and [the table below](#where-each-rule-comes-from) says
which ones are the fork's own.

The invariant is: **each object that was initialized is destroyed exactly once,
and nothing else is destroyed.**

## The rules

1.  **An object has one owner from the moment its initialization is complete.**
    The owner is a variable, the enclosing object, or, for a temporary, the
    statement or scope of rule 3. An object whose initialization did not
    complete, or did not run on this path, has no owner and is not destroyed.
2.  **Objects with the same owner are destroyed in the reverse order in which
    their initialization completed.** The order in which the compiler gives them
    storage does not matter.
3.  **A temporary lives until the end of its statement:** the `;` of an
    expression statement, the `)` of an `if` or `while` condition. One that is
    made in the initializer of a `let` or `var` lives as long as the scope of
    that declaration. One that is made in the scrutinee of a `match`, `if (let`
    or `while (let` lives as long as the names that the pattern binds. One that
    is made in a pattern or in one arm of an `if` expression is destroyed only
    on a path that made it.
4.  **Assignment replaces an object.** It initializes a temporary from the right
    side, destroys the old value, and moves the temporary into its place. The
    result must be as if it did that; a type can provide `Core.AssignWith`
    instead.
5.  **A move initializes an object from another one of the same type and ends
    the life of the source without a call of its destructor.** The compiler uses
    it only for a source that no code can name afterwards. A move is done part
    by part. A part that is a C++ class that Clang does not call trivially
    relocatable is moved with its C++ move constructor, and the destructor of
    the source part runs. Every other part is moved by its bytes.
6.  **Passing or returning an object by value makes no copy when the source is
    an initializing expression.** It initializes the parameter or the result
    directly, also when the function is C++. When the source is a named object,
    it is copied, and that is an error if its type has no copy. Who destroys a
    C++ parameter is what the C++ ABI says: on Linux, the caller.
7.  **C++ gets the same answers as Carbon.** The C++ class of a Carbon type has
    a destructor and a copy constructor that do what Carbon does. Where Carbon
    has no copy, the copy constructor is deleted.
8.  **A `choice` owns the payload of its current alternative.** Destroying,
    copying or moving it does that to this payload and to no other. A `choice`
    can be copied if all its payloads can.

## What a type answers

Three questions have one answer for each concrete type, and each part of the
compiler asks for it instead of having a list of the types that it supports:

| Question | Answers |
| --- | --- |
| How is it destroyed? | nothing to do; call `Core.Destroy`; cannot be destroyed |
| How is it copied? | by its bytes; call `Core.Copy`; cannot be copied |
| How is it moved? | by its bytes; part by part (rule 5); cannot be moved |

The answers for a tuple, struct, array, class, adapter or `choice` follow from
those for its parts and from the `impl`s of the type itself. In a generic they
are decided for each specific.

Something that the toolchain cannot do yet is an error at compile time. It is
never a leak, a second destruction or a copy of the bytes.

## Where each rule comes from

| Rule | Source |
| --- | --- |
| 1 | upstream: [object destruction](values.md#object-destruction). That a path which made no object destroys none follows from it. |
| 2 | upstream for [fields](classes.md); the fork for temporaries (F-046, F-064 in the [decision log](/fork/decision-log.md)) |
| 3 | upstream's leads, informally, for statements, conditions and declarations ([#7513](https://github.com/carbon-language/carbon-lang/pull/7513)); the fork for patterns and the arms of `if` expressions |
| 4 | upstream's leads ([#686](https://github.com/carbon-language/carbon-lang/issues/686)); no design page has it yet ([#2489](https://github.com/carbon-language/carbon-lang/issues/2489)) |
| 5 | the fork. Upstream calls its [move](README.md#move) provisional. |
| 6 | upstream: [initializing expressions](values.md#initializing-expressions); the C++ ABI |
| 7 | the fork, from upstream's goals for [interoperability](interoperability/philosophy_and_goals.md) |
| 8 | the fork |

When upstream decides one of the fork's rules, adopt its decision and change
this page.

## Not in 0.1

-   A move that a program can write, such as `~x`.
-   Unformed objects beyond what the toolchain has. Upstream is changing them in
    [#7640](https://github.com/carbon-language/carbon-lang/pull/7640).
-   Checks of lifetimes at compile time
    ([memory safety model](safety/README.md#carbons-memory-safety-model)).
