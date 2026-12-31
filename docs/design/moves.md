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
-   [A complete object and a base](#a-complete-object-and-a-base)
-   [How to transfer an object](#how-to-transfer-an-object)
-   [One transfer operation for each type](#one-transfer-operation-for-each-type)
-   [Storage that may be empty](#storage-that-may-be-empty)
-   [Changes to existing programs](#changes-to-existing-programs)

<!-- tocstop -->

## Replacement

This is the fork's design for the move in
[ownership rule 5](ownership.md#the-rules). The 0.1 toolchain only implements
part of it. [Below](#one-transfer-operation-for-each-type) is what the
constraint `Core.Movable` doesn't accept yet. A direct replacement in a checked
definition follows the steps below where the constraint is proven for the
destination type. Without the proof there is no error yet, and if the layout of
that type depends on a parameter, the old object is not destroyed. The error
waits until the types that such definitions replace today can have the proof: a
C++ object by itself that a constructor has to move, and `Core.Optional`.
[Upstream's move expression](README.md#move) remains provisional.

Keep the rules for [choosing an assignment](assignment.md#simple-assignment).
If the operation is an `AssignWith` call, including a selected C++ assignment
operator, that operation controls the update. For direct replacement of a live
object, the result must be as if the following happened in order.

1.  Finish initializing a temporary from the right operand while the old
    object is alive. This includes any conversion or copy. If control leaves
    the statement early, release the completed temporaries and parts as
    usual. The assignment has not destroyed the old object.
2.  Destroy the old object once. When replacing a base, use static
    destruction of just that base part. Dynamic destruction would also end
    the enclosing object's lifetime. Move the completed temporary into
    place. No recoverable exit can leave a hole between these steps.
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

`Core.Movable` is the compiler-provided constraint for this operation. The
name comes from [the generics design](generics/overview.md). It entails
`Core.Destroy`. It gives a program no method to call, and a program cannot
implement it. The source is one whole, exclusively owned temporary. The
destination can be any live object that a `ref T` or `T*` can designate. This
does not permit
extracting a single field from a live owner. `const T` by itself has no proof,
because nothing replaces a `const` object. As a part of another object it moves
as `T` does.

A checked definition must prove `Core.Movable` for the **destination type**
where it selects direct replacement. Check the initializer separately.
The proposed signature for replacing an object from a borrowed value is

```carbon
fn Replace[T: Core.Copy & Core.Movable](ref dst: T, src: T) { dst = src; }
```

`Copy` makes the temporary. A fresh initializer needs no such copy of its
result. `Destroy` alone says nothing about transferring it. A function which
only reads or destroys objects needs no move constraint.

For a destination such as `Box(T)`, derive its operation from its stored parts
or require a proof for `Box(T)` itself. For example, with a member `v: T`,
the following definition needs to replace the whole box. It can accept
a polymorphic member that can move as a complete object even when we cannot
replace an arbitrary base of that type.

```carbon
fn Put[T: (Core.Copy & Core.Destroy) where Box(.Self) impls Core.Movable](
    ref b: Box(T), v: T) { b = {.v = v}; }
```

A pointer to `T` is independent of the movement of `T`. A pair of `T`
needs transfer of both elements. A
[checked generic](generics/goals.md#checked-generics-will-be-checked-when-defined)
must work for every type the constraints admit. Instantiation supplies the
implementation of an established operation. It never repeats assignment lookup
with new candidates. A template may defer that lookup.

## A complete object and a base

Replacing a base changes its value and preserves the dynamic type of the
enclosing object. For example, let `D` extend `B` and override `Id`. After
assigning a `B` through a pointer to the base of a `D`, a call through that
pointer still reaches `D.Id`. The fields introduced by `D` keep their values.
See [subtyping](classes.md#with-inheritance-and-subtyping) and
[assignment with inheritance](classes.md#assignment-with-inheritance).

For each type, determine how to transfer it in each of two roles. An
operation may be available in one role alone.

-   **Complete object.** A local variable, a member field, an array element
    and a choice payload own their whole object, including any virtual
    bases. For this purpose a field is complete even when its enclosing
    object provides the storage. Its alignment and usable extent still
    depend on the layout of that storage.
-   **Base subobject.** A base contributes only its own part of the value.
    The most-derived object controls dispatch for the entire inheritance
    chain. The base does not own its enclosing object's virtual bases,
    extra fields or any storage they reuse.

Derive the operation for a whole Carbon object from each stored part
**in its role**. A class with a field of native type `V` needs the complete
operation for `V`. It can have that operation even if `V` has virtual bases
and cannot be replaced through an arbitrary `V*`. An abstract base can
participate in a derived object's transfer without a way to make a
standalone temporary of the abstract type.

For an unrestricted destination, `T: Core.Movable` requires a transfer that
works for every possible role. An adapter has the roles of its adapted type,
through every layer. Even a final adapter of an extensible class can refer to a
base. A final class that is not an adapter needs only the complete operation. A
pointer to an extensible class or a non-final native class can also designate a
base. If the two operations differ, the compiler must have a way to choose the
correct one at the use, or one operation that is safe in both roles. Having two
constructors and no way to choose between them is insufficient. A checked
function taking a `T*` cannot assume that every caller will pass the address of
a local variable.

## How to transfer an object

-   Transfer the object representation when doing so transfers the whole
    value and ends the source lifetime without further work. A user-defined
    copy, a trivial destructor or a register-passing convention alone cannot
    establish this property. Respect the data extent and alignment of the
    destination. Padding of a base or an overlapping member can contain
    another live field. A transfer of base data skips the virtual table
    pointer. Never copy dispatch state from the temporary over that of
    the enclosing object. A C++ class that is trivially copyable qualifies,
    also if its move constructor is deleted: no constructor runs.
-   Otherwise move the owned parts of a Carbon object in declaration order,
    starting with its base. Include the adapted object of an adapter. Move
    array elements in index order. An array of known length zero needs no
    element operation. Zero size alone says nothing about cleanup. Moving a
    Carbon object invokes neither its `Copy` nor its own `DestroyImpl` on the
    consumed source. When building a complete object, establish dispatch
    for its most-derived type, including the base parts. A polymorphic
    member has its own most-derived type. Carbon code cannot assume a
    stable address across a move.
-   For a `choice`, establish transfer for every alternative and execute it
    only for the active payload. A tag-only alternative owns no payload.
-   For a complete native C++ object that needs construction, use C++ overload
    resolution to initialize the destination from the owned source as an
    xvalue. This can select a copy constructor. The native source still
    requires destruction. After constructing the replacement, destroy
    these moved-from native subobjects once in reverse order of construction.
    Never also destroy their consumed Carbon parents. An exception that
    crosses into Carbon follows the
    [terminating boundary](error_handling.md#the-fenced-boundary-terminate-semantics).
-   For a native base use only a subobject operation that respects the
    enclosing layout. Destruction and construction must agree on who owns
    each virtual base. A complete object's operation handles each virtual
    base once. A base operation must leave them to that owner. When
    constructing a new complete object, build its bases with the dispatch
    required by their constructors, then establish the dispatch of the
    complete object. When replacing a base of a live object, preserve all
    dispatch pointers of the enclosing object, including those in secondary
    bases. Native calls during construction and destruction must also
    observe the dispatch required by C++. Restoring one pointer after such
    a call cannot correct dispatch already observed.

A deleted, inaccessible or ambiguous required operation prevents the proof
for that role. If the toolchain cannot implement a safe operation yet,
diagnose the unsupported use. Never fall back to copying the bytes of an
owner.

## One transfer operation for each type

This section is the plan for the toolchain. Today an assignment to a class,
tuple, struct or array calls the generated functions if a constructor has to
move a part of it, or if the copied bytes would include the virtual table
pointer of an object that it can be the base of. In a checked generic with the
proof, it also calls them if the layout depends on a parameter. In `Core` the
interfaces are `CompleteMovableImpl` and `MovableImpl`.

Any other assignment copies the bytes of the new value.

Except for some classes with a C++ base, below, an assignment to an object of an
extensible class with virtual functions never writes its virtual table pointer,
because the object can be the base of a derived one. So each object has the
pointer before the first assignment. An [unformed](README.md#unformed-state)
object has one too: a variable without an initializer gets the pointer of each
complete object in it when it is declared, including those in its fields and
elements. In `Core` the interface for this is `VtablePtrInit`. A function can
then assign the first value through a pointer to the variable. The unformed
state of a type isn't recognized by its pointer.

A C++ base that a constructor has to move can only be a part of these transfers
if its class has no virtual functions and no virtual bases. Its constructor and
destructor would write the pointer of the enclosing object. An assignment to an
object with another C++ base still builds the new value over the old one, which
is not destroyed. That also writes the pointer.

A `choice` can't use the functions yet, because that needs a test of its
discriminant. It moves by its bytes, and only accepts a payload that C++ can
pass in registers. `T: Core.Movable` also proves the constraint for a `choice`
that holds a `T`, so the constraint doesn't accept a type that a `choice` can
hold but can't move: one with a C++ object that a constructor has to move
although C++ can pass it in registers. Examples are a class with
`[[clang::trivial_abi]]`, and one that only defines its assignment operator. An
assignment to a concrete type with such a part does use the constructor.

Destruction has none of these limits, because each type has its own generated
operation behind an `impl` witness, and the loop over an array is in `Core`.
Transfer gets the same shape. Two interfaces in `Core` stand for the two
[roles](#a-complete-object-and-a-base):

-   **The complete transfer** builds an object in storage that has no live
    object, from a source of exactly the same type. After the bases are built,
    it writes the virtual table pointer of the complete object, because the
    constructor of a C++ base writes its own. A C++ base with virtual bases or
    several such pointers has no transfer until that is designed.
-   **The base transfer** replaces the value of any object that a `T*` can
    designate, whose old value was just destroyed. It never writes a virtual
    table pointer, because the object can be the base of another one.

If every object that a `T*` can designate is complete, the base transfer is the
complete transfer. This holds for a final class that is not an adapter, a tuple,
a struct, an array and a `choice`. The bases of such a class are then parts of a
complete object too.

The parts of an object use the complete transfer, except a base, which uses the
base transfer when the enclosing operation does. An abstract class has no
complete objects, but the complete transfer of a derived object moves an
abstract Carbon base field by field, as a part. An abstract C++ base that a
constructor has to move has no transfer until that is designed.

`Core.Movable` requires both. A `T*` can designate either kind of object, and a
class with a field of type `T` needs the complete transfer of that field.

The compiler rejects an `impl` of these interfaces outside `Core`. The
constraint requires them without extending them, so `a.MoveTo` and `a.EndSource`
don't name their functions. They can't be `private`, because the `impl` for
arrays is in another library of `Core`. So a program can still write a qualified
call, as it can for `Core.SubobjectDestroy.Op`. Such a call is unsupported:
`EndSource` on a live object ends it, and its owner destroys it again.

Each interface has two functions:

-   `MoveTo` moves the parts of the source in declaration order or index order,
    and leaves the moved-from C++ objects alive.
-   `EndSource` destroys these C++ objects in the reverse order and does nothing
    else.

There are two functions because the moved-from objects end only after the whole
replacement is built. One function that did both for each part would print
`move3 end0 move4 end0` for an array of two objects instead of
`move3 move4 end0 end0`. Moving doesn't change the discriminant of a `choice`,
so `EndSource` finds the same alternative as `MoveTo`.

A type whose bytes move its value in a role has a trivial witness for that role:
`MoveTo` copies the data extent, `EndSource` does nothing, and no function is
generated. The bytes of a class with a virtual table pointer can move a complete
object, but not the base of another one. A type without a witness for a role
can't be transferred in that role.

## Storage that may be empty

The direct first write through `slot unsafe as T`, where `slot` is
`Core.MaybeUnformed(T)` and has no live object, initializes storage. It
has no old object to destroy. Casting a pointer to `T*` provides no evidence
that its target is empty. A later assignment through a live reference is
replacement. Keep the rules for an [unformed object](README.md#unformed-state).

An arbitrary `MaybeUnformed(T)` carries no information about the presence
of a `T`. A type containing that slot can move only if the bytes move a
`T`. Even a proof of `T: Core.Movable` does not suffice. Calling a constructor
on the slot could read an object that was never initialized.

[Optional](optional.md) must carry that information in its storage before
supporting a non-byte move of its payload. With a `choice`, `Some` moves its
payload and `None` moves none. Replacing `Some(x)` with `None` destroys `x`
once. Repeating the assignment destroys no payload. Preserve the existing
[null pointer representation](/proposals/p006357-c-interop-mapping-pointer-types.md)
of `Core.Optional(T*)`.

## Changes to existing programs

Some assignments work today only because the initializer writes directly
over the old object. The following restrictions apply when implementing
this rule. They leave first initialization available.

-   A checked definition that uses direct replacement needs the proof above.
    A bound of `Copy & Destroy` alone is insufficient. An arbitrary base
    destination can prevent that proof even when a field of the same type
    can move as part of its enclosing object.
-   Consider a field whose native class has a constructor from an integer,
    a deleted copy constructor and no move constructor. Being able to
    construct the field from the integer does not guarantee transfer of
    an existing field. If neither byte transfer nor construction from an
    xvalue is available, the enclosing class loses direct replacement.
    It can implement `AssignWith` to update its existing field instead.
-   A `Core.Optional(T)` can hold a value that can be copied from a
    borrowed source but cannot be moved. For example, a C++ class can
    accept a const reference for a copy and delete its move constructor.
    If its bytes cannot move it either, `slot = Core.Optional(T).Some(x)`
    loses direct replacement even when `slot` holds `None`. The Optional
    itself is already live. Initialize a new Optional instead, for example
    `var next: Core.Optional(T) = Core.Optional(T).Some(x);`. This constructs
    the copy in its final storage.
-   A first write to raw storage through a pointer, `*p = value` with
    `p = &slot unsafe as C(T)*`, already counts as replacement where the layout
    of `C(T)` is fixed. In a checked definition it now also does where the
    layout depends on a parameter and the proof holds without a constraint, for
    example if `C(T)` only has a `T` in an `array(T, 0)`. The same goes for a
    type with a C++ part that a constructor has to move, also in a checked
    definition, which was built in place before. The destructor then runs on
    uninitialized storage. For an extensible class with virtual functions, the
    virtual table pointer isn't written either. Use
    `slot unsafe as C(T) = value;` instead.
-   A user-defined slot containing a flag and `MaybeUnformed(T)` loses
    direct replacement when the bytes cannot transfer a `T`. For example,
    a C++ object may contain a pointer to its own field that its constructor
    must establish. The compiler cannot infer what a user's flag means.
    Use a `choice` with an active payload or define an assignment operation
    that understands the flag and the lifetime of the stored object.
