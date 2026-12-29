# Optional

<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

**Status:** Fork design (F-015, 2026-10-13): `Core.Optional` as implemented in
the fork's prelude, core/prelude/types/optional.carbon; toolchain status: OP-1
landed 2026-10-13, and OP-2 landed 2026-10-14: an Optional destroys the value it
holds, `Get()` fails-stop on an empty value, `Core.Optional(bool)` and nested
pointer-niche Optionals read correctly, and only `Core.Optional(T*)` may be
declared without an initializer. Upstream has no approved design for
`Core.Optional` (proposal p006357, future work).

<!-- toc -->

## Table of contents

-   [Overview](#overview)
-   [The type](#the-type)
    -   [The API](#the-api)
    -   [A class, not a choice](#a-class-not-a-choice)
    -   [Storage and the null niche](#storage-and-the-null-niche)
-   [Comparison](#comparison)
-   [Ownership and lifetime](#ownership-and-lifetime)
-   [Propagation and iteration](#propagation-and-iteration)
-   [Pattern matching](#pattern-matching)
-   [C++ interoperability](#c-interoperability)
-   [0.1 limits](#01-limits)
-   [Alternatives considered](#alternatives-considered)
-   [References](#references)

<!-- tocstop -->

## Overview

`Core.Optional(T)` holds either no value or one value of type `T`. Upstream's
design already depends on it in four places, and this page is the fork's design
for those uses:

-   **Nullable pointers.** "There are no null pointers in Carbon. To represent a
    pointer that may not refer to a valid object, use the type `Optional(T*)`."
    ([Pointer types](README.md#pointer-types)); "Optional pointers are expected
    to serve nullable use cases" ([Values](values.md#pointers)).
-   **Iteration.** `Iterate.Next` returns `Optional(ElementType)`, and a `for`
    loop runs until it returns an empty value
    ([`Iterate` interface](control_flow/loops.md#iterate-interface)).
-   **Error propagation.** `Optional(T)` implements `Try`, so `?` propagates
    absence ([Error handling](error_handling.md#optional-and-user-types),
    decision D9).
-   **C++ interoperability.** A nullable C++ `T*` maps to `Core.Optional(T*)`
    (proposal
    [p006357](/proposals/p006357-c-interop-mapping-pointer-types.md)).

Upstream records the gap itself: "While we do not yet have an approved design
for the `Core.Optional` type, it is already in use in the design of `for`
statements" (p006357), and the prelude calls the API a placeholder. This page is
the fork's answer, fork design F-015, recorded in the fork decision log for
after-the-fact veto. It adopts the type as the prelude implements it, adds
comparison, and states the ownership rules. The [0.1 limits](#01-limits)
section lists each filed limit of the 0.1 toolchain against it, with the
condition under which each closes.

A typical use tests for a value before reading it:

```carbon
fn ValueOr(o: Core.Optional(i32), fallback: i32) -> i32 {
  if (o.HasValue()) {
    return o.Get();
  }
  return fallback;
}
```

## The type

`Core.Optional(T)` is a class holding either no value ("empty", made by
`None()`) or one value of type `T` (made by `Some(v)`). It adapts the storage
type `T.(OptionalStorage.Type)`: by default a `{MaybeUnformed(T), bool}` pair,
and for a pointer type `T*` a single `MaybeUnformed(T*)` word in which the null
pointer is the empty value, so `Core.Optional(T*)` has a C++ pointer's ABI and
is what a nullable C++ `T*` imports as. `OptionalStorage` is private, so in 0.1
every `T` must be `Core.Copy & Core.Destroy` (the default storage's bound) or a
pointer, and generic code names `Core.Copy & Core.Destroy` for its `T` (W-176).

| Member | Meaning |
| --- | --- |
| `fn None() -> Self` | the empty value |
| `fn Some(value: T) -> Self` | a value holding a copy of `value` (one `Copy`) |
| `fn HasValue(self) -> bool` | whether it holds a value |
| `fn Get(self) -> T` | a copy of the held value; requires `HasValue()`, and fails-stop on an empty value |
| `impl forall [T: OptionalStorage] Optional(T) as Copy` | copies the held value, if any |
| `impl forall [T: type] Optional(T*) as UnformedInit` | a pointer-niche Optional may be declared without an initializer; any other may not (W-200) |
| `ImplicitAs(Optional(T))` from `T`, from any `U: ImplicitAs(T)` and from `Optional(U)` | `Some` of the (converted) value; empty stays empty |
| `final impl forall [T: Destroy & OptionalStorage] Optional(T) as Try where .ContinueType = T and .BreakType = ()` | `o?` continues with the value or propagates absence as `()` (D9) |
| `final impl forall [T: Destroy & OptionalStorage & Eq] Optional(T) as EqWith(Optional(T))` | `==` and `!=` ([Comparison](#comparison)) |
| `final impl forall [T: Destroy & OptionalStorage & Ordered] Optional(T) as OrderedWith(Optional(T))` | `<`, `<=`, `>` and `>=` ([Comparison](#comparison)) |

Not provided, on purpose or as a filed limit: `.Some` and `.None` patterns and
`match` over an Optional (W-177); an explicit `as` between Optionals of
different payloads (W-175); comparison with a bare `T` or with `Cpp.nullptr`
(W-178); declaring a non-pointer Optional without an initializer (W-200).

### The API

The public declarations of core/prelude/types/optional.carbon, with function
bodies elided:

```carbon
class Optional(T: OptionalStorage) {
  fn None() -> Self;
  fn Some(value: T) -> Self;
  fn HasValue(self) -> bool;
  fn Get(self) -> T;
  adapt T.Type;
}

impl forall [T: type] Optional(T*) as UnformedInit {}

impl forall [T: OptionalStorage] Optional(T) as Copy;

final impl forall [T: Destroy & OptionalStorage] Optional(T) as Try
    where .ContinueType = T and .BreakType = ();

impl forall [T: OptionalStorage, U: OptionalAs(T)]
    U as ImplicitAs(Optional(T));

final impl forall [T: Destroy & OptionalStorage & Eq]
    Optional(T) as EqWith(Optional(T));

final impl forall [T: Destroy & OptionalStorage & Ordered]
    Optional(T) as OrderedWith(Optional(T));
```

The storage, private to the prelude:

```carbon
private interface OptionalStorage {
  let Type: Destroy;
  fn None() -> Type;
  fn Some(self) -> Type;
  fn Has(value: Type) -> bool;
  fn Get(value: Type) -> Self;
  fn Copy(value: Type) -> Type;
}

private class DefaultOptionalStorage(T: Copy & Destroy) {
  var value: MaybeUnformed(T);
  var has_value: bool;
}

impl forall [T: Copy & Destroy] T as OptionalStorage
    where .Type = DefaultOptionalStorage(T);

impl forall [T: Copy & Destroy] DefaultOptionalStorage(T) as Destroy;

final impl forall [T: type] T* as OptionalStorage
    where .Type = MaybeUnformed(T*);

private interface OptionalStorageEq(T: Destroy & OptionalStorage & Eq);
private interface OptionalStorageOrdered(
    T: Destroy & OptionalStorage & Ordered);

impl forall [T: Destroy & OptionalStorage & Eq]
    T.(OptionalStorage.Type) as OptionalStorageEq(T);
impl forall [T: Copy & Destroy & Eq]
    DefaultOptionalStorage(T) as OptionalStorageEq(T);
impl forall [T: Destroy & OptionalStorage & Ordered]
    T.(OptionalStorage.Type) as OptionalStorageOrdered(T);
impl forall [T: Copy & Destroy & Ordered]
    DefaultOptionalStorage(T) as OptionalStorageOrdered(T);
```

The three conversions behind the public `ImplicitAs` impl go through a private
interface:

```carbon
private interface OptionalAs(T: OptionalStorage) {
  fn Convert(self) -> Optional(T);
}

final impl forall [T: OptionalStorage]
    T as OptionalAs(T);

impl forall [T: Destroy & OptionalStorage, U: ImplicitAs(T)]
    U as OptionalAs(T);

impl forall [T: Destroy & OptionalStorage,
             U: Destroy & OptionalStorage & ImplicitAs(T)]
    Optional(U) as OptionalAs(T);
```

### A class, not a choice

The design's own examples spell `Optional` as a `choice` with alternatives
`.Some` and `.None` ([Sum types](sum_types.md#choice-declarations)), and as a
class that implements `Match`
([User-defined sum types](sum_types.md#user-defined-sum-types)). The fork's
error-handling step kept the prelude's class (fork decision D-EH-1, which
resolved SF-9: "`Core.Optional` KEEPS its placeholder class identity") and left
re-platforming it onto `choice` to the Optional design, W-058, which is this
page. F-015 keeps the class (fork decision D-OP-7), because the names and the
layout it has are already load-bearing:

-   the toolchain's `for` calls `HasValue` and `Get` by name
    (toolchain/check/handle_loop_statement.cpp);
-   the C++ mapping finds the type by its name, `Optional`
    (toolchain/sem_ir/type_info.cpp), and a nullable C++ `T*` must keep a C++
    pointer's ABI;
-   the `Try` impl's signature is fixed by the error-handling design (D9);
-   `Main.Run`'s `argv` parameter is a `Core.Optional(char*)*`.

Comparison does not need a `choice`, so F-015 keeps the class and records
matchability as a limit (W-177, [Pattern matching](#pattern-matching)).

### Storage and the null niche

A `Core.Optional(T)` is the storage type `T.(OptionalStorage.Type)`, adapted.
The default storage is `DefaultOptionalStorage(T)`, a `MaybeUnformed(T)` value
beside a `bool` that says whether it holds one; `Some` copies its argument into
the unformed field, and `Get` reads it back as a `T`. A pointer type `T*` has
its own `final` storage impl, a single `MaybeUnformed(T*)`, in which
`"pointer.make_null"` is the empty value and `HasValue()` is a null test. That
is what proposal p006357 requires: "This places a constraint on the
implementation of `Core.Optional(T*)` that it has the same ABI as a C++ pointer,
including that the "none" state is represented with a C++ null pointer
representation."

The fork plans to replace the default pair with a private `choice`. One
alternative is empty and the other holds a `T`. The tag identifies the live
payload to the compiler. A flag beside an arbitrary
[possibly empty slot](moves.md#storage-that-may-be-empty) gives the compiler
no such information. The public class, its bounds and the nullable pointer
representation stay the same. Libraries and clients that embed the default
storage must be rebuilt together when its layout changes.

Before the switch, the compiler must support both construction at the final
address and [safe replacement](moves.md#replacement) through checked code.
For example, a C++ class may allow a copy from a const reference and delete
its move constructor. `Some`, `Get` and copying a present Optional must still
work. Each makes one copy directly in the storage it initializes. To move a
choice the compiler needs a transfer operation for every alternative. It
executes only the operation for the active one.

At the switch, generated destruction of the active alternative replaces
the manual destruction of the payload. Keep an empty `DestroyImpl` on the
default storage to preserve [W-196](#ownership-and-lifetime). It does no
payload work. The pointer specialization retains trivial destruction.

`OptionalStorage` is private (its declaration says "TODO: Decide how to expose
this in the public API"), so user code cannot name it. A type outside the
prelude can therefore be the payload of a `Core.Optional` only through one of
the two public storage impls: it is `Core.Copy & Core.Destroy`, or it is a
pointer. Generic code says so in its bounds:
`fn F[T: Core.Eq & Core.Copy & Core.Destroy](a: Core.Optional(T))`. A bound of
`Core.Eq` alone is rejected with "cannot convert type `T` that implements
`Core.Eq` into type implementing `Core.OptionalStorage`". The design's
`class Optional(T: Movable)` keeps the storage bound out of the public API
([Specialization](generics/details.md#specialization)); until the fork does the
same, a non-copyable value cannot be held (W-176).

## Comparison

`Core.Optional(T)` implements `Core.EqWith(Core.Optional(T))` when `T` is
`Core.Eq`, and `Core.OrderedWith(Core.Optional(T))` when `T` is `Core.Ordered`;
neither requires the other. Two empty values are equal. An empty value and a
non-empty value are not equal. Two non-empty values are equal exactly when their
values are equal under `T`'s `==`, and `!=` on them is `T`'s `!=`. An empty
value orders before every non-empty value, two empty values are equivalent, and
two non-empty values order as their values do under `T`'s `<`, `<=`, `>` and
`>=`. Both operands have the type `Core.Optional(T)`: there is no comparison
with a bare `T`, with `Cpp.nullptr`, or with `Core.Optional(U)` for another `U`.

With `a` and `b` of type `Core.Optional(T)`, and `x` and `y` their values when
they hold one:

| Expression | both empty | `a` empty, `b` not | `a` not, `b` empty | both hold values |
| --- | --- | --- | --- | --- |
| `a == b` | true | false | false | `x == y` |
| `a != b` | false | true | true | `x != y` |
| `a < b` | false | true | false | `x < y` |
| `a <= b` | true | true | false | `x <= y` |
| `a > b` | false | false | true | `x > y` |
| `a >= b` | true | false | true | `x >= y` |

This is the table of C++'s `[optional.relops]` for two `std::optional<T>`
operands, where `!=` on two engaged operands is the contained type's `!=`, and
the order Rust derives for `Option<T>`, in which `None` compares less than any
`Some`. Because the two agree, a C++ program over `std::optional<int>` is a
differential oracle for Carbon's `Core.Optional(i32)` comparisons. The relation
is an equivalence when `T`'s `==` is one, the order is transitive and consistent
under reversal when `T`'s is, and equality refines the order when `T`'s equality
refines `T`'s order, as
[Compatibility of equality and ordering](expressions/comparison_operators.md#compatibility-of-equality-and-ordering)
asks. That section also places no requirement that a type with an ordering has
an equality, which is why the two impls are independent: a payload that is only
`Core.Ordered` gives Optionals that order and do not compare equal.

The operands must have the same type because "the `EqWith` overload is selected
without considering possible implicit conversions"
([Equality](expressions/comparison_operators.md#equality)). The remedy that
section names, the
[`like` operator](generics/details.md#like-operator-for-implicit-conversions),
is not implemented (W-178), so `o == 5` and `o == Cpp.nullptr` have no impl,
and an `Optional(i32)` does not compare with an `Optional(i64)`. The
conditional impls are
[conditional conformance](generics/details.md#conditional-conformance), whose
motivating example is the same shape: a container compared with another
container with the same element type when the element type is comparable.

Generic code compares Optionals by naming the payload's constraint:

```carbon
fn Same[T: Core.Eq & Core.Copy & Core.Destroy](a: Core.Optional(T),
                                               b: Core.Optional(T)) -> bool {
  return a == b;
}
```

A checked generic may also compare a `Core.Optional(T)` that it creates, such
as `Core.Optional(T).Some(a) == b` or a `let` of that type: every storage type
is `Core.Destroy`, so the generic can destroy the Optional it made.

A pointer-niche `Core.Optional(T*)` compares exactly when `T*` is `Core.Eq`,
which every pointer type is: the prelude implements `T* as Core.EqWith(T*)` by
address for every `T`
([Built-in comparisons and implicit conversions](expressions/comparison_operators.md#built-in-comparisons-and-implicit-conversions),
F-025), so two `Core.Optional(i32*)` values are equal when both are empty or
both hold the same address. A library that owns a class `C` may implement
`C* as Core.EqWith(C*)`; that impl is used for `C*` instead of the prelude's,
and `Core.Optional(C*)` then compares through it. That impl must be declared
in the same file before any use that looks up `C* as Core.EqWith(C*)`, such as
`==` or `!=` on two `C*`; a use before it is an error.
`Core.Optional(bool)` and `Core.Optional(Core.Optional(U*))` compare, and are
read and copied, like any other payload. For a payload that exists only at
compile time, such as `Core.IntLiteral`, comparing two `Core.Optional(T)` values
passes check and then crashes the compiler in lowering, as a checked generic's
`==` on `Core.IntLiteral` does without Optional (W-195).

For example, with a library's own pointer equality, which compares the objects
the pointers refer to instead of their addresses, `Core.Optional(C*)` values
compare through the null niche:

```carbon
class C {
  var v: i32;
}

impl C* as Core.EqWith(C*) {
  fn Equal(self, other: C*) -> bool { return self->v == other->v; }
  fn NotEqual(self, other: C*) -> bool { return self->v != other->v; }
}

fn SameC(a: Core.Optional(C*), b: Core.Optional(C*)) -> bool {
  return a == b;
}
```

A comparison of two non-empty values compares the held values in place, with
no `Copy` and no `Destroy` of `T` per operand, as the comparison operators
design asks: `EqWith`'s operations and the members of an `OrderedWith`
implementation "should have no observable side-effects" (fork work item W-352,
realigned 2026-11-05).

Each comparison tests `HasValue()` on its operands before it reads a held
value, so the storage of an empty operand is never read. Neither operand is
moved, changed or destroyed.

The impls are `final`: when `T` is `Core.Eq`, no other library can change what
`==` means on `Core.Optional(T)`. Proposal p5337 makes a non-final impl that a
`final` impl completely subsumes an error; the 0.1 toolchain reports it only
where the impl would be used, not at its declaration (W-179).

`final` is a choice, not a necessity: `EqWith` and `OrderedWith` have no
associated constants, so generic code type-checks without it. It is chosen
because comparison is part of the type's definition, as for the prelude's
integer comparisons (`Int(N)` with `Int(M)`) and floating-point comparisons,
which are `final` too. A
payload that is not `Core.Eq` is not matched by the final impl, so its library
may still implement `Core.Optional(Q) as Core.EqWith(Core.Optional(Q))` and
define `==` on its Optionals. Every pointer type is `Core.Eq`, so the final impl
matches every `Core.Optional(C*)`: a library changes `==` on `Core.Optional(C*)`
only through `impl C* as Core.EqWith(C*)`, and its own
`impl Core.Optional(C*) as Core.EqWith(Core.Optional(C*))` is the subsumed impl
that the paragraph above makes an error. The prelude may declare these `final`
impls because it declares the root of their `Self` type
([Libraries that can contain a `final` impl](generics/details.md#libraries-that-can-contain-a-final-impl)).

An accepted design already presupposes this equality: in
[Pattern matching](pattern_matching.md#alternative-patterns), "a pattern of the
form `Optional(T).None` is an expression pattern and is compared using `==`"
(proposal p002188).

## Ownership and lifetime

An `Optional(T)` owns the value it holds: `Some(v)` stores a copy of `v`,
copying an `Optional(T)` copies its value, and destroying a non-empty
`Optional(T)` destroys its value, once. `Core.Optional(T*)` has nothing to
destroy and is trivially destructible, so a union may have a
`Core.Optional(T*)` field.

The rule is C++'s for `std::optional` and Rust's for `Option`, and the
destructors proposal's `Optional` sketch destroys its value exactly when it
holds one ("`if (me.holds_value) value.Destroy();`", proposal p001154, a
considered alternative). The default storage holds the value in a
`MaybeUnformed(T)`, which runs no destructor of its own, and declares the
`Destroy` that destroys the value when it holds one. `Core.Optional(T)` adapts
its storage, and an adapter is destroyed as its adapted type, and is trivially
destructible exactly when that type is (fork design F-016,
[Adapters](classes.md#adapters)), so destroying the Optional runs that
`Destroy`. The pointer niche's storage, a `MaybeUnformed(T*)`, declares none,
so `Core.Optional(T*)` stays trivially destructible and keeps the union fields
that [Unions](unions.md#trivially-destructible-and-trivially-copyable-types)
admits; a `Destroy` declared on `Optional(T)` itself would have reached the
pointer niche too.

Under [Trivial destruction](values.md#trivial-destruction), a type has trivial
destruction only if it and all of its subobjects use the default
implementation of `Core.Destroy`. The default storage has its own, so it does
not, and by F-016 neither is `Core.Optional(T)` for a non-pointer `T`, even
when `T` is trivially destructible: a `Core.Optional(i32)` is not a union field
type, and destroying one tests whether it holds a value and, when it does,
calls the value's destroy, which for `i32` is an out-of-line call that does
nothing (W-196). Proposal p001154's way to make it conditional, a
`TrivialDestructor` impl for `Optional(U)` when `U` has one, was considered
there and not adopted, and proposal p007362 makes an impl of `TrivialDestroy` by
a user an error. Because the storage's destroy reads whether it holds a
value, only `Core.Optional(T*)` may be declared without an initializer and left
unformed, as `Core.Buf` may not be (W-200). The programs
fork/conformance/programs/stdlib/optional_destroys_value.carbon,
optional_destroy_diff.carbon, the second with a C++ `std::optional` oracle, and
optional_cpp_class_destroy.carbon state the rule.

Comparisons never move, copy or destroy a held value: two non-empty operands
are compared in place, and an empty operand's storage is not read
([Comparison](#comparison)).

`Get()` requires `HasValue()`. On an empty value it fails-stop: it writes
`carbon: Core.Optional.Get on an empty value; terminating` to standard error and
aborts, as a `Core.Slice` bounds violation does. So `Get()` never returns the
unformed storage, and for `Core.Optional(T*)` never returns a null pointer,
which is the safety design's TY4 ("null is never a hole", F-013).

`Core.Optional(T)` is not `Core.Plain` for any `T` (F-013, D-SAFE-9): its value
sub-object exists only when it holds one, so under Strict Carbon assigning an
`Optional` through a shared path is an invalidating operation.

An empty Optional is a live object. [Direct replacement](moves.md#replacement)
finishes the right operand while the old object is live. An early exit
leaves the old object intact. On success, destroy the old object once and
consume the temporary. Replacing `Some(x)` with `None` destroys the stored
copy of `x`. Clearing the same Optional again destroys no payload. A selected
`AssignWith` operation controls its own update. A containing class destroys
its Optional fields after its own destructor runs.

The fork still has [assignment failures](/fork/causes.toml) (W-160).
Under the [move design](moves.md) a checked function that directly replaces
an Optional must prove that the destination type is movable. Constructing,
reading, copying or destroying one needs no such proof.

## Propagation and iteration

`?` on a `Core.Optional(T)` continues with the held value or propagates absence:
the `Try` impl has `ContinueType = T` and `BreakType = ()`
([Error handling](error_handling.md#optional-and-user-types), decision D9).
There is no implicit bridge to `Core.Result` (D9): inside a function that
returns `Core.Result(T, E)`, `?` on an Optional propagates absence as the `()`
that its `Try` impl breaks with, so it compiles only when `()` converts to `E`.
For `E = ()`, absence propagates as `.Failure(())` (spelled `.Err(())` until
EH-C, 2026-11-09, W-346); for any other `E` it is a
conversion error from `()` to `E`. The landed `Try` body
dispatches through `HasValue()` and `Get()`, the same two-way split as the
design's `match` sketch, because `Core.Optional` is not a choice. `?` builds a
`Core.ControlFlow(T, ())`, which is a `choice`, and in 0.1 a `choice` payload
must be a scalar or a pointer (SF-6), so `o?` on an Optional of a class or a
tuple is rejected, as `?` on a `Core.Result` of one is: the Sum types bullet's
W-010 residue.

A `for` loop over a type that implements `Iterate` calls its `Next`, which
returns `Optional(ElementType)`, and stops at the first empty value; until
`Core.Optional` is matchable (W-320), the toolchain calls `HasValue()` and
`Get()` by name in place of the design's `match`, as upstream's checker does
under its TODO
([Loop desugaring](control_flow/loops.md#loop-desugaring), its fork amendment
of 2026-10-21).
Because `Core.Optional(T)` needs `T: Copy & Destroy` (W-176), so does
`Iterate.ElementType`: a range of non-copyable values cannot be iterated yet
(core/prelude/iterate.carbon, "TODO: Support iterating ranges of non-copyable
values").

## Pattern matching

`Core.Optional` is a class, not a `choice`, and is not matchable in 0.1: there
are no `.Some` and `.None` patterns and no `match` over it (W-177). The pattern
matching design's `Optional(T).None`, an expression pattern compared using `==`,
names a value; in this design `None` is a function, `Optional(T).None()`.

Code tests `HasValue()` and then calls `Get()`, or uses `?`. The
[Sum types](sum_types.md#user-defined-sum-types) design's `Match` interface,
through which a class becomes matchable, is not implemented. The examples in the
design that match on `Optional`, in [Sum types](sum_types.md),
[Pattern matching](pattern_matching.md#alternative-patterns) and the `Try`
sketch of [Error handling](error_handling.md#the-coretry-interface), and the
safety design's examples EX-M-5 and EX-M-6, wait on W-177, which may close by
`Match` for classes or by a `choice` that keeps the constraints of
[A class, not a choice](#a-class-not-a-choice); no redesign of `Core.Optional`
as a choice comes from this design.

> **Fork amendment (2026-10-21, DR-0 D-DR-1, DR-1).** Under fork/rulebook.md
> R32, matchability is not a fork limit chosen here: upstream designs
> `Optional`'s matching as a class implementing `Match`
> (docs/design/sum_types.md), and the fork takes that route, not a `choice`
> (DR-0 rejected the `choice` conversion). Its patterns are `.Some(<pattern>)`
> and, because `None` is a function here, `.None()` (sum_types.md:214-222);
> where this page says "`.Some` and `.None` patterns" it means those. W-177
> closes with W-320, which waits on a conflict in upstream's own pages over how
> `Match` declares `Continuation` (W-324), and the examples that match on
> `Optional` wait with it.

## C++ interoperability

A nullable C++ `T*` imports as `Core.Optional(T*)`, and `Core.Optional(T*)`
exports as `T*`; the null niche makes the two the same bits. `Cpp.nullptr`
converts to `Optional(T*).None()`. Two C++ pointers of the same type compare by
address in Carbon, and so do two `Core.Optional(T*)` values that hold them.

An imported C++ class can be held, and `Some`, `HasValue()` and `Get()` work;
destroying a non-empty Optional of one runs the class's C++ destructor on the
held copy. If its `operator==` makes it `Core.Eq`, in 0.1 `==` on two
`Core.Optional(T)` values for such a class `T` fails to check with "semantics
TODO: `interop with non-identifier package name`" at the prelude's `Optional`
class: the comparison would need the toolchain to name the `Core` package from
C++, which it does not yet do (toolchain/check/cpp/export.cpp, W-049).

A C++ `std::optional<T>` keeps its C++ class and has a Carbon sum type,
`Core.CppCompat.StdOptional(T)`
([Sum types](sum_types.md#c-stdoptional-and-stdvariant), fork decision
F-020). For a `T` that is a concrete scalar or pointer payload type, it
converts to and from `Core.Optional(T)` in one implicit step, through that
sum type and the prelude's `ImplicitAs` impls, and a `Core.Optional(T)`
argument is offered to C++ overload resolution as `std::optional<T>`;
`Core.Optional(T*)` keeps the nullable-pointer mapping above. A
`Core.Optional(T)` is not matched through that sum type: it is not
matchable in 0.1 ([Pattern matching](#pattern-matching)). No exported
signature names `Core.Optional(T)` for a non-pointer `T` (W-049) (amended
2026-11-05, SV-1, re-derived after DR-1's W-322).

## 0.1 limits

Each limit is a filed fork work item, with the condition under which it closes:

-   **W-172: a float or character literal argument for a
    `T: Core.Copy & Core.Destroy` parameter aborts check.**
    `Core.Optional(f64).Some(2.5)` is an example; bind a typed value first
    (`let f: f64 = 2.5;`). Closes when the toolchain handles literal types
    there.
-   **W-175: no explicit `as` between Optionals of different payloads.**
    Closes with the design's own example,
    `impl forall [U: type, T: As(U)] Optional(T) as As(Optional(U))`; the
    implicit direction exists.
-   **W-176: the payload must be `Core.Copy & Core.Destroy`, or a pointer.**
    Closes when the storage bound leaves the public API, as in the design's
    `Optional(T: Movable)`.
-   **W-177: `Core.Optional` is not matchable.** Closes when `.Some` and
    `.None` patterns over it are implemented, by `Match` for classes or by a
    `choice` that keeps the constraints of
    [A class, not a choice](#a-class-not-a-choice).
-   **W-178: the `like` operator is not implemented.** Closes when `like`
    lands; the comparisons then admit implicit operand conversions only if the
    design says so.
-   **W-179: a non-final impl that a `final` impl completely subsumes is
    diagnosed only where it is used.** Closes when its declaration is
    diagnosed, as proposal p5337 specifies.
-   **W-196: `Core.Optional(T)` for a non-pointer `T` is not trivially
    destructible.** See [Ownership and lifetime](#ownership-and-lifetime): a
    `Core.Optional(i32)` is not a union field type, and destroying one tests
    whether it holds a value and calls the value's out-of-line destroy, where
    C++'s `std::optional<int>` is trivially destructible. Closes when a
    conditional rule for trivial destruction is designed and adopted.
-   **W-200: only `Core.Optional(T*)` may be declared without an
    initializer.** An unformed default storage would leave the flag that says
    whether it holds a value uninitialized for its destroy to read. For the
    same reason, a class with a non-pointer `Core.Optional` field, or an
    adapter of one, must not implement `Core.UnformedInit`, as one with a
    `Core.Buf` field must not: the toolchain accepts the impl, but its unformed
    object's destroy reads that flag. Closes when a variable's destroy runs
    only once it is formed, as for `Core.Buf` (W-115).
-   **W-195: a checked generic's `==` on a compile-time-only type aborts
    lowering.** `Core.Optional(Core.IntLiteral)` values compare through the
    generic impl, which lowers `Core.IntLiteral`'s compile-time-only `==` as a
    run-time call; `Eq2(1, 2)` for `fn Eq2[T: Core.Eq](a: T, b: T)` aborts the
    same way. Closes when such a call is evaluated at compile time or
    diagnosed.
-   **W-049: comparing `Core.Optional(T)` for an imported C++ class `T` fails
    to check.** See [C++ interoperability](#c-interoperability). Filed by the
    C++ export work. Closes when the toolchain can name the `Core` package
    from C++.
-   **Assignment does not destroy the overwritten value** (W-160, filed by the
    strings workstream). Closes with assignment that destroys the old value.

## Alternatives considered

-   **Comparison between different payload types** (C++'s
    `optional<T> == optional<U>`). The conditional-conformance example compares
    containers with the same element type, Rust's `Option` agrees, and a
    second, overlapping `final` blanket impl would interact with every other
    `EqWith` blanket's specialization rules for no requirement.
-   **Comparison with a bare value or with `Cpp.nullptr`** (C++'s `opt == v`
    and `opt == std::nullopt`). `EqWith` is selected without implicit
    conversions, with `like` as the mechanism; two impls per direction per
    operand type would also make `Optional(Optional(T)) == Optional(T)`
    ambiguous between nesting levels.
-   **A comparison member in `OptionalStorage`, or a builtin.** It changes the
    private interface that every storage implements; the in-place comparison
    (W-352) instead adds two private interfaces over the storage type, whose
    fallback compares the values `T.Get` returns.
-   **Rebuilding `Optional` as a `choice` now.** The pointer ABI, the `Try`
    signature, the names the toolchain's `for` calls until `Core.Optional` is
    matchable (W-320) and the C++ mapping's name all constrain it, and
    comparison does not need it (W-177).
-   **A `Destroy` declared on `Optional(T)` itself.** It makes every Optional
    nontrivially destructible, the pointer niche included, so a
    `Core.Optional(T*)` union field stops compiling; the default storage's
    `Destroy`, reached because an adapter is destroyed as its adapted type, does
    not reach the niche.
-   **Amending TY4 to name `Get()`'s precondition instead of checking it.**
    That would describe a hole rather than close it; the check costs nothing in
    a `for` loop, whose own `HasValue()` test makes it dead after optimization.
-   **The dated note above the placeholder TODO as a multi-line comment.** Every
    debug-info and diagnostic line number below it moves, which moves goldens
    that never compare an Optional.
-   **Non-`final` comparison impls.** A payload's library could then silently
    redefine `==` on its Optionals even when the payload is `Core.Eq`.
-   **`NotEqual` by the interface default, `not Equal`.** Every prelude
    same-type comparison defines `NotEqual` itself, and C++ uses the contained
    type's `!=`; for a `T` whose `!=` is not the negation of its `==`, the
    default would disagree with that rule.
-   **A pointer `==` in this design.** It is its own design (F-025), which
    this design uses through `T*`'s `Core.Eq`.

## References

-   Proposal
    [p006357: C++ Interop: Mapping pointer types](/proposals/p006357-c-interop-mapping-pointer-types.md):
    the nullable pointer mapping, the null-pointer ABI constraint, and an
    Optional design as future work
-   Proposal
    [p001885: `for` statement and user types](/proposals/p001885-for-statement-and-user-types.md)
    and [Loops](control_flow/loops.md#for)
-   [Comparison operators](expressions/comparison_operators.md)
-   [Generics: conditional conformance](generics/details.md#conditional-conformance),
    [`final` impl declarations](generics/details.md#final-impl-declarations) and
    [specialization](generics/details.md#specialization)
-   [Sum types](sum_types.md)
-   [Error handling](error_handling.md), decision D9
-   [Milestones](/docs/project/milestones.md): "Optional", under "Types with
    important language support"
-   Proposal
    [p002188: Pattern matching syntax and semantics](/proposals/p002188-pattern-matching-syntax-and-semantics.md)
-   Proposals [p001154: Destructors](/proposals/p001154-destructors.md) and
    [p007362: Regularise Carbon destructors](/proposals/p007362-regularise-carbon-destructors.md),
    and [Values: object destruction](values.md#object-destruction)
-   Proposal
    [p005337: Interface extension and `final impl` update](/proposals/p005337-interface-extension-and-final-impl-update.md)
-   [Unions](unions.md#trivially-destructible-and-trivially-copyable-types)
-   Fork: [fork/decision-log.md](/fork/decision-log.md) (F-015, F-016)
