# Moving a value into place on assignment

<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

<!-- toc -->

## Table of contents

-   [Replacement](#replacement)
-   [What the definition must establish](#what-the-definition-must-establish)
-   [How to transfer an object](#how-to-transfer-an-object)
-   [Storage that may be empty](#storage-that-may-be-empty)

<!-- tocstop -->

## Replacement

This is the fork's design for the move in
[ownership rule 5](ownership.md#the-rules). The 0.1 toolchain only implements
part of it. The proposed constraint `Core.Move` is not available yet.
[Upstream's move expression](README.md#move) remains provisional.

Keep the rules for [choosing an assignment](assignment.md#simple-assignment).
If the operation is an `AssignWith` call, including a selected C++ assignment
operator, that operation controls the update. For direct replacement of a live
object, the result must be as if the following happened in order.

1.  Finish initializing a temporary from the right operand while the old
    object is alive. This includes any conversion or copy. If control leaves
    the statement early, release the completed temporaries and parts as
    usual. The assignment has not destroyed the old object.
2.  Destroy the old object once, then move the entire completed temporary
    into its place. No recoverable exit can leave a hole between these steps.
3.  The move consumes the temporary. Its value now lives in the destination.
    Only the destination has the obligation to destroy that value. Other
    temporaries end at their normal boundaries.

For example, suppose a copy adds 100 and destruction prints the negation of
the object's value. For `a = b` with `a` holding 7 and `b` holding 8, the
copy produces 108 while 7 is still alive. Destruction prints `-7`. There is
no second copy and no `-108` until the replacement itself dies. For `a = a`
starting at 7 the copy produces 107 before destruction prints `-7`.

A scalar can stay in a register. Constant folding must preserve the same
order and lifetime effects. Using the old destination as the result slot
while the initializer still reads it can lose a value. For example, swapping
two fields by assigning a pair built from them must read both old fields
before writing either one.

## What the definition must establish

`Core.Move` is a compiler-provided constraint. It entails `Core.Destroy` and
guarantees transfer of one whole, exclusively owned temporary into any
permitted destination of the type. There is no method a program can call or
implement. A field can be the destination. The source of this operation is
always the complete replacement, never a field taken from a live owner.

A checked definition must prove `Core.Move` for the **destination type**
where it selects direct replacement. Check the initializer separately.
The proposed signature for replacing an object from a borrowed value is

```carbon
fn Replace[T: Core.Copy & Core.Move](ref dst: T, src: T) { dst = src; }
```

`Copy` makes the temporary. A fresh initializer needs no such copy of its
result. `Destroy` alone says nothing about transferring it. A function which
only reads or destroys objects needs no move constraint.

For a destination such as `Box(T)`, derive its operation from its stored parts
or require a proof for `Box(T)` itself. A pointer to `T` is independent of the
movement of `T`. A pair of `T` needs transfer of both elements. A
[checked generic](generics/goals.md#checked-generics-will-be-checked-when-defined)
must work for every type the constraints admit. Instantiation supplies the
implementation of an established operation. It never repeats assignment lookup
with new candidates. A template may defer that lookup.

## How to transfer an object

Decide how each concrete type moves once. Every use of the type must agree.

-   Transfer the object representation when doing so transfers the whole
    value and ends the source lifetime without further work. A user-defined
    copy, a trivial destructor or a register-passing convention alone cannot
    establish this property. Respect the data extent and alignment of the
    destination. Padding of a base can contain another live field.
-   Otherwise move the owned parts of a Carbon object in declaration order,
    starting with its base. Include the adapted object of an adapter. Move
    array elements in index order. An array of known length zero needs no
    element operation. Zero size alone says nothing about cleanup. Moving a
    Carbon object invokes neither its `Copy` nor its own `DestroyImpl` on the
    consumed source. Carbon code cannot assume a stable address across a move.
-   For a `choice`, establish transfer for every alternative and execute it
    only for the active payload. A tag-only alternative owns no payload.
-   For a native C++ object that requires construction, use C++ overload
    resolution to initialize the destination from the owned source as an
    xvalue. This can select a copy constructor. The native source still
    requires destruction. After constructing the replacement, destroy
    these moved-from native subobjects once in reverse order of construction.
    Never also destroy their consumed Carbon parents. An exception that
    crosses into Carbon follows the
    [terminating boundary](error_handling.md#the-fenced-boundary-terminate-semantics).

A deleted, inaccessible or ambiguous required operation prevents the proof.
So does a native operation that would corrupt an enclosing object. For
example, a complete-object constructor can write the tail padding of a
base or initialize virtual bases belonging to a more derived class.
A `T*` alone cannot identify the enclosing object. If the toolchain cannot
implement a safe operation yet, diagnose the unsupported use. Never fall
back to copying the bytes of an owner.

## Storage that may be empty

The direct first write through `slot unsafe as T`, where `slot` is
`Core.MaybeUnformed(T)` and has no live object, initializes storage. It
has no old object to destroy. Casting a pointer to `T*` provides no evidence
that its target is empty. A later assignment through a live reference is
replacement. Keep the rules for an [unformed object](README.md#unformed-state).

An arbitrary `MaybeUnformed(T)` carries no information about the presence
of a `T`. A type containing that slot can move only if the bytes move a
`T`. Even a proof of `T: Core.Move` does not suffice. Calling a constructor
on the slot could read an object that was never initialized.

[Optional](optional.md) must carry that information in its storage before
supporting a non-byte move of its payload. With a `choice`, `Some` moves its
payload and `None` moves none. Replacing `Some(x)` with `None` destroys `x`
once. Repeating the assignment destroys no payload. Preserve the existing
[null pointer representation](/proposals/p006357-c-interop-mapping-pointer-types.md)
of `Core.Optional(T*)`.
