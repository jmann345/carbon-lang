# Assignment

<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

<!-- toc -->

## Table of contents

-   [Overview](#overview)
-   [Syntax](#syntax)
-   [Simple assignment semantics](#simple-assignment-semantics)
-   [Compound assignment semantics](#compound-assignment-semantics)
-   [Built-in types](#built-in-types)
-   [Tuples, structs, choice types, and data classes](#tuples-structs-choice-types-and-data-classes)
-   [Extensibility](#extensibility)
    -   [Simple assignment](#simple-assignment)
    -   [Arithmetic](#arithmetic)
    -   [Bitwise and bit-shift](#bitwise-and-bit-shift)
    -   [Defaults](#defaults)
-   [Alternatives considered](#alternatives-considered)
-   [References](#references)

<!-- tocstop -->

## Overview

Values can be assigned to variables using the `=` operator:

```
var a: i32 = 5;
a = 6;
```

For each binary [arithmetic](expressions/arithmetic.md) or
[bitwise](expressions/bitwise.md) operator `$`, a corresponding compound
assignment `$=` is provided that performs the operation in-place:

```
// Same as `a = a + 1;`
a += 1;
// Same as `a = a << 3;`
a <<= 3;
```

In addition, increment and decrement operators are provided:

```
// Same as `a = a + 1;`
++a;
// Same as `a = a - 1;`
--a;
```

These simple assignment, compound assignment, increment, and decrement operators
can only be used as complete statements, not as subexpressions of other
operators, even when parenthesized:

```
var n: i32;
// Error, assignment is not permitted as a subexpression.
if (F() and (n = GetValue()) > 5) {
}
```

User-defined types can define the meaning of these operations by
[implementing an interface](#extensibility) provided as part of the Carbon
standard library.

## Syntax

The operands of these operators can be any [expression](expressions/README.md).
However, the first operand must be modifiable because it is passed to a
`(ref self: Self)` parameter, which disallows most expression forms other than:

-   The name of a `var` binding.
-   A dereference of a pointer.
-   Array indexing that produces a modifiable result.
-   Member access naming a field, where the object is one of these expressions.

## Simple assignment semantics

A simple assignment statement is intended to exactly mirror the semantics of
initialization. The following two code snippets should have the same meaning if
they are both valid:

```
// Declare and initialize.
var v: T = init;
```

```
// Declare separately from initialization.
// Requires that `T` has an unformed state.
var v: T;
v = init;
```

This equivalence is not enforced, but when an object is in an unformed state,
running the assignment function is _optional_, just like running the destructor
is. If the assignment function is not run, the object will be directly
initialized from the right-hand side instead. The type is still required to
implement `AssignWith` for the assignment to be valid.

```
class C { ... }
fn F() -> C {
  returned var c: C = {...};
  // `&c` here is `&x` for the first call to `F()`.
  // `&c` here can be `&y` for the second call  to `F()`.
  return var;
}
fn G() {
  var x: C = F();
  var y: C;
  y = F();
}
```

## Compound assignment semantics

The syntax `a $= b;` is intended to be syntactic sugar for `a = a $ b;`, except
as follows:

-   A type might be able to provide a more efficient implementation for the
    compound assignment form than for the uncombined form.
-   A type might not be able to, or might not want to, provide the uncombined
    form at all, for example because creating a new instance requires additional
    resources that might not be available, such as a context object or an
    allocator.

The syntactic sugar is implemented by a [default implementation](#defaults) of
`$=` in terms of `$` and `=`.

In contrast, `++a;` and `--a;` are not simply syntactic sugar for `a = a + 1;`
and `a = a - 1;`. Instead, we interpret these operators as meaning "move to the
next value" and "move to the previous value". These operations may be available
and meaningful in cases where adding an integer is not a desirable operation,
such as for an iterator into a linked list, and may not be available in cases
where adding an integer is meaningful, such as for a type representing a
rational number.

## Built-in types

Integers and floating-point types, `bool`, and pointer types support simple
assignment with `=`. The right-hand operand is implicitly converted to the type
of the left-hand operand, and the converted value replaces the value of that
operand.

Compound assignment `$=` for integer and floating point types is
[provided automatically](#defaults) for each supported operator `$`.

For integer types, `++n;` and `--n;` behave the same as `n += 1;` and `n -= 1;`
respectively. For floating-point types, these operators are not provided.

## Tuples, structs, choice types, and data classes

> **Fork status (2026-10-14).** No accepted proposal states these rules:
> proposal 2511 leaves the semantics of assignment for these types to leads
> issue 686, below, whose answer no proposal incorporates yet. The 0.1
> toolchain implements the following.

A tuple or a struct assigns element by element from a value of the same type,
including a tuple or struct literal; struct fields are matched by name, so
`s = {.b = 6, .a = 5};` assigns `.a` from `5`. A class whose fields are all
accessible assigns from a struct literal that names every field. A choice value
assigns as a whole.

```carbon
import Core library "io";

choice Light {
  Red,
  Green
}

class Point {
  var x: i32;
  var y: i32;
}

fn Run() -> i32 {
  // Tuples and structs assign element by element, from a literal or from
  // another object of the same type.
  var t: (i32, i32) = (1, 2);
  t = (3, 4);
  var s: {.a: i32, .b: i32} = {.a = 1, .b = 2};
  let other: {.a: i32, .b: i32} = {.a = 5, .b = 6};
  s = other;
  // A class assigns from a struct literal naming every field.
  var p: Point = {.x = 0, .y = 0};
  p = {.x = 7, .y = 8};
  // A choice value assigns as a whole.
  var light: Light = Light.Red;
  light = Light.Green;
  Core.Print(t.0 + t.1);
  Core.Print(s.a + s.b);
  Core.Print(p.x + p.y);
  match (light) {
    case .Red => { Core.Print(0); }
    case .Green => { Core.Print(1); }
  }
  // The right-hand side reads the old value, so this exchanges the elements.
  t = (t.1, t.0);
  Core.Print(t.0);
  return 0;
}
```

This prints `7`, `11`, `15`, `1`, and `4`. It compiles only with the fork's
toolchain, where choice values are copyable; the upstream nightly reports
``cannot copy value of type `Light` ``, and it does not implement `match`
([`match` in the 0.1 toolchain](pattern_matching.md#match-in-the-01-toolchain)).

Assigning one class object from another copies it, so the class must implement
`Core.Copy`, which a class does not do by default:

```carbon
class Point {
  var x: i32;
  var y: i32;
}

fn Reset(ref p: Point, q: Point) {
  p = q;
}
```

The toolchain reports ``cannot copy value of type `Point` ``.

When the right-hand side reads the object being assigned, it reads the old
value. With `t` holding `(1, 2)`, `t = (t.1, t.0);` leaves `(2, 1)`, and
`s = {.a = s.b, .b = s.a};` does the same to a struct holding `.a = 1` and
`.b = 2`. Binding the right-hand side first,
`let u: (i32, i32) = (t.1, t.0); t = u;`, gives the same result. Leads issue
686, linked below, was answered in 2022: by default, assignment initializes a
temporary from the right-hand side, destroys the destination, and moves the
temporary into it, and a type may customize assignment where a different
approach is more efficient. No proposal incorporates that answer yet (proposal
2511 does not;
[issue 2489](https://github.com/carbon-language/carbon-lang/issues/2489) tracks
one). The 0.1 toolchain differs in two ways. It destroys the old value of the
destination when its layout is known and a copy of its bytes moves the object,
including in a checked generic with a fixed layout. If the layout depends on a
parameter, a checked generic destroys the old value only where `Core.Movable` is
[proven](moves.md#replacement) for the type of the destination (fork work item
W-160). A class, tuple, struct or array with a C++ subobject whose class is not
trivially relocatable, such as a tuple of `Cpp.std.string`, is [moved by its
parts](moves.md#how-to-transfer-an-object), also in a checked generic with that
proof. This is not done yet if such a subobject is in a choice or in
`Core.Optional`, if it is itself the base of a Carbon class, if it has no usable
constructor for the move, or if the destination is an adapter of a C++ class. A
checked generic whose layout depends on a parameter also doesn't do it for the
types that `Core.Movable` [doesn't accept
yet](moves.md#one-transfer-operation-for-each-type). There, the right-hand side
initializes the object in place, and so must not read it, and its old value is
not destroyed.

For the first write to `s: Core.MaybeUnformed(T)`, use the direct form
`s unsafe as T = value;`. The toolchain recognizes this as initialization
when deciding whether to destroy an old value. A write through a pointer,
`*(&s unsafe as T*) = value;`, counts as replacement. This also applies in a
checked generic when the layout is fixed or `Core.Movable` is proven. If `T`
has a destructor, that write can run it on uninitialized storage. Only use the
pointer form once the object exists.

See leads issue
[#686: Operation order in struct/class assignment/initialization](https://github.com/carbon-language/carbon-lang/issues/686)

## Extensibility

Assignment operators can be provided for user-defined types by implementing the
following families of interfaces. Implementations of these interfaces are
provided for built-in types as necessary to give the semantics described above.

### Simple assignment

```
// Simple `=`.
interface AssignWith(U: type) {
  fn Op(ref self, other: U);
}
constraint Assign { extend AssignWith(Self); }
```

Given `var x: T` and `y: U`:

-   The statement `x = y;` is rewritten to `x.(AssignWith(U).Op)(y);`.

> **Fork status.** The 0.1 toolchain performs this rewrite for a live object
> when impl lookup, at the statement, finds an impl of `AssignWith(U)` for the
> type of `x`, with `U` the type of `y` as written. A write through a compatible
> cast that removes a layer of `MaybeUnformed`, as in `slot unsafe as T = y;`
> for `slot: Core.MaybeUnformed(T)`, initializes the first object in the slot.
> It requires a valid initializer and skips assignment operator lookup and
> destruction of an old object. A reference to that live object can then be used
> for ordinary assignment.
>
> An assignment to a live class, struct or union imported from C++ calls
> the `operator=` that C++ overload resolution selects
> ([operator interoperability](interoperability/README.md#the-operator-interoperability-model)).
> That includes an object of type `partial C` for such a class `C`: C++
> constructed it, so it is complete. Only a Carbon impl of `AssignWith(U)` for
> `partial C` itself is called ahead of `operator=`. C++ decides which right
> operands that assignment accepts, except as described below for a right
> operand that C++ accepts only as a value: a conversion to the class that only
> a Carbon `ImplicitAs` impl provides is not applied, and `x = y as Cpp.C`
> applies it. Such a class also implements `AssignWith(U)` through impl lookup,
> by the `operator=` that C++ selects for a non-const lvalue of the class and a
> value of type `U`, so a checked generic that requires `Assign` or
> `AssignWith(U)` accepts it and calls that `operator=`, also for a temporary
> argument. A Carbon value is a `const` object to C++, so for a class that
> declares the usual copy and move assignments this is copy assignment, and a
> template `operator=` can be selected instead. When C++ has no viable candidate
> for the operands as written, the statement looks up `AssignWith(U)`, and that
> C++ impl is selected ahead of a Carbon impl of `AssignWith(U)` for the C++
> type: the Carbon impl is called only when C++ has no viable `operator=` for a
> value either, and a deleted, inaccessible or ambiguous selection for a value
> is an error. So an `operator=` that takes only `const U&&` is called for a
> right operand that names a variable, which C++ itself rejects. In a template,
> an assignment whose left operand or the type of either operand depends on a
> template parameter is decided when the template is instantiated, by these same
> rules applied to the specific's operands. Every other assignment is performed
> directly: the right operand, converted to the type of the left operand,
> initializes a temporary, which is then moved to the left operand, with the two
> differences
> [described above](#tuples-structs-choice-types-and-data-classes).
> `Core.Int(N)`, `Core.UInt(N)`, `Core.Float(N)`, `Core.Char`, `bool` and every
> pointer type implement `AssignWith(Self)`, with a `final` impl, and
> `AssignWith(U)` for every `U` that implicitly converts to them, so they
> satisfy `Assign`. Other built-in types, such as the literal types, and tuples,
> structs and choice types have no impl and are assigned directly. Three
> consequences differ from the rule above and are pinned by tests: a type with
> an impl for one `U` is still assigned directly from any other right-hand type
> that converts to it; a checked generic that does not require `AssignWith`
> assigns directly whatever type it is given; and an assignment above the
> declaration of its impl in the same file is direct and is not diagnosed. The
> first includes a right operand of type `const C` where the impl is for
> `AssignWith(C)`: `U` is `const C`, as it is for the other operators, and no
> test pins that instance yet. See fork decisions
> [F-022, F-023 and F-024](/fork/decision-log.md).

### Arithmetic

```
// Compound `+=`.
interface AddAssignWith(U: type) {
  fn Op(ref self, other: U);
}
constraint AddAssign { extend AddAssignWith(Self); }
```

```
// Compound `-=`.
interface SubAssignWith(U: type) {
  fn Op(ref self, other: U);
}
constraint SubAssign { extend SubAssignWith(Self); }
```

```
// Compound `*=`.
interface MulAssignWith(U: type) {
  fn Op(ref self, other: U);
}
constraint MulAssign { extend MulAssignWith(Self); }
```

```
// Compound `/=`.
interface DivAssignWith(U: type) {
  fn Op(ref self, other: U);
}
constraint DivAssign { extend DivAssignWith(Self); }
```

```
// Compound `%=`.
interface ModAssignWith(U: type) {
  fn Op(ref self, other: U);
}
constraint ModAssign { extend ModAssignWith(Self); }
```

```
// Increment `++`.
interface Inc { fn Op(ref self); }
// Decrement `--`.
interface Dec { fn Op(ref self); }
```

Given `var x: T` and `y: U`:

-   The statement `x += y;` is rewritten to `x.(AddAssignWith(U).Op)(y);`.
-   The statement `x -= y;` is rewritten to `x.(SubAssignWith(U).Op)(y);`.
-   The statement `x *= y;` is rewritten to `x.(MulAssignWith(U).Op)(y);`.
-   The statement `x /= y;` is rewritten to `x.(DivAssignWith(U).Op)(y);`.
-   The statement `x %= y;` is rewritten to `x.(ModAssignWith(U).Op)(y);`.
-   The statement `++x;` is rewritten to `x.(Inc.Op)();`.
-   The statement `--x;` is rewritten to `x.(Dec.Op)();`.

### Bitwise and bit-shift

```
// Compound `&=`.
interface BitAndAssignWith(U: type) {
  fn Op(ref self, other: U);
}
constraint BitAndAssign { extend BitAndAssignWith(Self); }
```

```
// Compound `|=`.
interface BitOrAssignWith(U: type) {
  fn Op(ref self, other: U);
}
constraint BitOrAssign { extend BitOrAssignWith(Self); }
```

```
// Compound `^=`.
interface BitXorAssignWith(U: type) {
  fn Op(ref self, other: U);
}
constraint BitXorAssign { extend BitXorAssignWith(Self); }
```

```
// Compound `<<=`.
interface LeftShiftAssignWith(U: type) {
  fn Op(ref self, other: U);
}
constraint LeftShiftAssign { extend LeftShiftAssignWith(Self); }
```

```
// Compound `>>=`.
interface RightShiftAssignWith(U: type) {
  fn Op(ref self, other: U);
}
constraint RightShiftAssign { extend RightShiftAssignWith(Self); }
```

Given `var x: T` and `y: U`:

-   The statement `x &= y;` is rewritten to `x.(BitAndAssignWith(U).Op)(y);`.
-   The statement `x |= y;` is rewritten to `x.(BitOrAssignWith(U).Op)(y);`.
-   The statement `x ^= y;` is rewritten to `x.(BitXorAssignWith(U).Op)(y);`.
-   The statement `x <<= y;` is rewritten to
    `x.(LeftShiftAssignWith(U).Op)(y);`.
-   The statement `x >>= y;` is rewritten to
    `x.(RightShiftAssignWith(U).Op)(y)`;.

Implementations of these interfaces are provided for built-in types as necessary
to give the semantics described above.

### Defaults

When a type provides both an assignment and a binary operator `$`, so that
`a = a $ b;` is valid, Carbon provides a default `$=` implementation so that
`a $= b;` is valid and has the same meaning as `a = a $ b;`.

This defaulting is accomplished by a parameterized implementation of
`OpAssignWith(U)` defined in terms of `AssignWith` and `OpWith`:

```
impl forall [U: type, T: OpWith(U) where .Self impls AssignWith(.Self.Result)]
    T as OpAssignWith(U) {
  fn Op(ref self, other: U) {
    // Here, `$` is the operator described by `OpWith`.
    *self = *self $ other;
  }
}
```

If a more efficient form of compound assignment is possible for a type, a more
specific `impl` can be provided:

```
impl like MyString as AddWith(like MyString) {
  // Allocate new memory and perform addition.
}

impl MyString as AddAssignWith(like MyString) {
  // Reuse existing storage where possible.
}
```

## Alternatives considered

-   [Allow assignment as a subexpression](/proposals/p002511-assignment-statements.md#allow-assignment-as-a-subexpression)
-   [Allow chained assignment](/proposals/p002511-assignment-statements.md#allow-chained-assignment)
-   [Do not provide increment and decrement](/proposals/p002511-assignment-statements.md#do-not-provide-increment-and-decrement)
-   [Treat increment as syntactic sugar for adding `1`](/proposals/p002511-assignment-statements.md#treat-increment-as-syntactic-sugar-for-adding-1)
-   [Define `$` in terms of `$=`](/proposals/p002511-assignment-statements.md#define--in-terms-of-)
-   [Do not allow overloading the behavior of `=`](/proposals/p002511-assignment-statements.md#do-not-allow-overloading-the-behavior-of-)
-   [Treat the left hand side of `=` as a pattern](/proposals/p002511-assignment-statements.md#treat-the-left-hand-side-of--as-a-pattern)
-   [Different names for interfaces](/proposals/p002511-assignment-statements.md#different-names-for-interfaces)

## References

-   Leads issue
    [#451: Do we want variable-arity operators?](https://github.com/carbon-language/carbon-lang/issues/451)
-   Proposal
    [#257: Initialization of memory and variables](https://github.com/carbon-language/carbon-lang/pull/257)
-   Proposal
    [#1083: Arithmetic](https://github.com/carbon-language/carbon-lang/pull/1083)
-   Proposal
    [#1178: Rework operator interfaces](https://github.com/carbon-language/carbon-lang/pull/1178)
-   Proposal
    [#1191: Bitwise and shift operators](https://github.com/carbon-language/carbon-lang/pull/1191)
-   Proposal
    [#2511: Assignment statements](https://github.com/carbon-language/carbon-lang/pull/2511)
