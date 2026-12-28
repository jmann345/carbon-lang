# Templates

<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

<!-- toc -->

## Table of contents

-   [Status](#status)
-   [Overview](#overview)
    -   [Types with template parameters](#types-with-template-parameters)
    -   [Functions with template parameters](#functions-with-template-parameters)
    -   [Overloading](#overloading)
    -   [Constraining templates with interfaces](#constraining-templates-with-interfaces)
-   [Templates in the 0.1 toolchain](#templates-in-the-01-toolchain)

<!-- tocstop -->

## Status

> **Fork status (2026-10-14).** Template generics are accepted: proposal 2200
> makes them part of Carbon, with the terminology of proposal 2138 and the
> name-lookup rules of question-for-leads issue 949 and proposal 989, and the
> [language overview](README.md#checked-and-template-parameters) summarizes the
> accepted design. The [overview](#overview) below is an older sketch, kept
> unchanged. The sketch differs from proposal 2200 itself, among other ways:
> proposal 2200 type-checks the expressions that do not depend on a template
> parameter where the function is defined, while the sketch says that
> instantiation type-checks the whole definition; proposal 2200 lets a
> specialization change only an implementation and rejects ad hoc API
> specialization (its "Alternatives considered"), which the sketch's
> Overloading section anticipates; and its template constraints, below, answer
> the open question of the sketch's last section.
>
> Dated fork notes in the sketch mark where it and the 0.1 toolchain differ:
> the illustrative `buf(T)`, two uses of a template type parameter in a class,
> the `Convert(i, f32)` example, deduction through a class's arguments, and
> specialization. What the 0.1 toolchain implements is documented, with
> examples that compile, in
> [Templates in the 0.1 toolchain](#templates-in-the-01-toolchain), whose
> limits list differences between the 0.1 toolchain and proposal 2200 measured
> so far; neither those lists nor the fork notes is a complete comparison.
>
> Template constraints are accepted: proposal 818 introduced
> `template constraint` declarations, whose member requirements proposal 2200
> specifies, and fork decision F-010 adds `require` validity blocks and boolean
> predicates. [Template constraints](generics/template_constraints.md)
> specifies all three, and the toolchain implements member requirements;
> `require` blocks and predicates are fork work item W-028.
>
> **Fork note (TP-1, 2026-11-02).** The integrated-templates work (TP-1)
> resolved many of the limits listed in
> [Templates in the 0.1 toolchain](#templates-in-the-01-toolchain), and of the
> fork notes in the sketch; each resolved limit and note keeps its text and is
> marked resolved, with the date, and the limits measured after TP-1 are
> listed with them.

## Overview

Carbon templates follow the same fundamental paradigm as C++ templates: they are
instantiated, resulting in late type checking, duck typing, and lazy binding.
They both enable interoperability between Carbon and C++ and address some
(hopefully limited) use cases where the type checking rigor imposed by generics
isn't helpful.

### Types with template parameters

When parameterizing a user-defined type, the parameters can be marked as
template parameters. The resulting type-function will instantiate the
parameterized definition with the provided arguments to produce a complete type
when used. Note that only the parameters marked as having this template behavior
are subject to full instantiation -- other parameters will be type checked and
bound early to the extent possible. For example:

```
class Stack(template T: type) {
  var storage: buf(T);

  fn Push(ref self, value: T);
  fn Pop(ref self) -> T;
}
```

This both defines a parameterized type (`Stack`) and uses one (`buf`). Within
the definition of the type, the template type parameter `T` can be used in all
of the places a normal type would be used, and it will only by type checked on
instantiation.

> **Fork note (2026-10-14).** `buf(T)` is illustrative; Carbon has no `buf`
> type, and the fork's heap buffer is `Core.Buf(T)` ([Slices](slices.md)). In
> the 0.1 toolchain, the class `Holder(template T: type)` in
> [Templates in the 0.1 toolchain](#templates-in-the-01-toolchain) compiles and
> runs; the next note and the limits listed there show uses of `T` in such a
> class that are rejected or that stop the compiler.
> (Amended by TP-1, 2026-11-02: the uses that the next note shows now compile
> and run; an out-of-line definition of such a class's member whose signature
> names a member of `T`, such as `T.U`, is still rejected even when it is
> written exactly as the declaration, fork work item W-254.)

> **Fork note (2026-10-14).** In the 0.1 toolchain, not every use of `T` in the
> definition waits for instantiation, and not every use that waits succeeds. A
> method of `Stack` that declares `var y: T;` without an initializer is
> rejected where the class is defined, with
> ``cannot convert type `T` into type implementing `Core.DefaultOrUnformed` ``
> (fork work item W-127). In a class `Holder(template T: type)`
> whose method `First` returns `self.item[0]`, a call of `First` on a
> `Holder(array(i32, 2))` is rejected with ``unable to monomorphize specific
> `First(array(i32, 2))` `` and the note ``cannot access member of interface
> `Core.IndexWith(Core.IntLiteral)` in type `array(i32, 2)` that does not
> implement that interface`` (W-192), although an `array(i32, 2)` member can be
> indexed in a class without a template parameter.
>
> **Fork note (TP-1, 2026-11-02).** Both forms in the note above are resolved:
> `Peek` on a `Stack(i32)` whose `top` is 6 returns 6, with impl lookup for
> `T` delayed until the method is instantiated, and `First` on a
> `Holder(array(i32, 2))` holding `(8, 9)` returns 8, indexing the array
> member as an array.

### Functions with template parameters

Both deduced and explicit function parameters in Carbon can be marked as
template parameters. When called, the arguments to these parameters trigger
instantiation of the function definition, fully type checking and resolving that
definition after substituting in the provided (or computed if deduced)
arguments. The runtime call then passes the remaining arguments to the resulting
complete definition.

```
fn Convert[template T: type](source: T, template U: type) -> U {
  var converted: U = source;
  return converted;
}

fn Foo(i: i32) -> f32 {
  // Instantiates with the `T` deduced argument set to `i32` and the `U`
  // explicit argument set to `f32`, then calls with the runtime value `i`.
  return Convert(i, f32);
}
```

Here we deduce one type parameter and explicitly pass another. It is not
possible to explicitly pass a deduced type parameter, instead the call site
should cast or convert the argument to control the deduction. The explicit type
is passed after a runtime parameter. While this makes that type unavailable to
the declaration of _that_ runtime parameter, it still is a template parameter
and available to use as a type even within the remaining parts of the function
declaration.

> **Fork note (2026-10-14).** Under the accepted
> [implicit conversion rules](expressions/implicit_conversions.md), `i32` does
> not implicitly convert to `f32`, so the toolchain rejects this instantiation
> with ``unable to monomorphize specific `Convert(i32, f32)` ``. The same
> function with an `i64` target compiles and runs, as in
> [Templates in the 0.1 toolchain](#templates-in-the-01-toolchain).

> **Fork note (2026-10-14).** In the 0.1 toolchain, a deduced template
> parameter is not computed from a class's arguments. With
> `class Holder(T: type)`, a call of
> `fn GetTemplate[template T: type](h: Holder(T)) -> T` on a `Holder(i32)` is
> rejected with ``cannot deduce value for generic parameter `T` ``, while the
> same declaration with a checked parameter, `[T: Core.Copy]`, deduces `T` as
> `i32`; a parameter of type `Holder(T)*`, or `Vec(N)` for
> `class Vec(template N: i32)`, behaves the same (fork work item W-193).
>
> **Fork note (TP-1, 2026-11-02).** The deduction is implemented:
> `GetTemplate(h)` deduces `T` as `i32` from `Holder(T)`, as the checked
> declaration does, and the `Holder(T)*` and `Vec(N)` forms deduce `T` and
> `N` the same way.
>
> **Fork note (TP-2, 2026-11-16).** The deduction is withdrawn again (fork
> work item W-396): since TP-2 the toolchain defers every call whose callee or
> argument depends on a template parameter, as upstream's does, so
> `GetTemplate(h)` is rejected again with
> ``cannot deduce value for generic parameter `T` ``, as on upstream's nightly,
> while `GetChecked(h)` still deduces `T` as `i32`; the `Holder(T)*` and
> `Vec(N)` forms are withdrawn the same way. See the TP-2 fork note in
> [Templates in the 0.1 toolchain](#templates-in-the-01-toolchain).
>
> **Fork note (2026-12-19).** The deduction works again (fork work item W-396,
> decision F-033): `GetTemplate(h)` deduces `T` as `i32` from `Holder(T)`
> again, as `GetChecked(h)` does, and the `Holder(T)*` and `Vec(N)` forms deduce
> `T` and `N` the same way. The call that forms `Holder(T)` is still deferred,
> as upstream's is; deduction reads through it.

### Overloading

An important feature of templates in C++ is the ability to customize how they
end up specialized for specific types. Because template parameters (whether as
type parameters or function parameters) are pattern matched, we expect to
leverage pattern matching techniques to provide "better match" definitions that
are selected analogously to specializations in C++ templates. When expressed
through pattern matching, this may enable things beyond just template parameter
specialization, but that is an area that we want to explore cautiously.

> **Fork note (2026-10-14).** The 0.1 toolchain does not specialize templates
> by pattern matching. An [overload set](functions_overloading.md) can combine
> members for specific types with a member that has a template parameter; the
> set is resolved in declaration order (fork decision F-009).

### Constraining templates with interfaces

Because we consider only specific _parameters_ to be templated and they could be
individually migrated to a constrained interface using the
[checked-generics system](README.md#generics), constraining templates themselves
may be less critical. Instead, we expect parameterized types and functions may
use a mixture of checked and template generic parameters based on where they are
constrained.

Fork amendment (2026-10-12, F-010 / SC-1): template parameters may be
constrained by interfaces and named constraints (nominally, exactly as checked
parameters are) and additionally by _template constraints_ — structural member
requirements, `require` validity blocks, and boolean predicates. The full
design is [Template constraints](generics/template_constraints.md), fixed by
fork decision
[F-010](/fork/decision-log.md);
member requirements are implemented (a `template constraint` whose body declares
`fn Get(self) -> i32;`, constraining a `[template T: HasGet]` binding); validity
blocks and predicates are the SC-B2 workstream. In 0.1, interfaces are not
satisfied structurally in any phase; whether that rule is permanent or
0.1-scoped is open sub-fork
[F-010j](generics/template_constraints.md#open-sub-forks).

## Templates in the 0.1 toolchain

The toolchain implements template parameters: a binding marked `template` in a
deduced parameter list (`[template T: type]`), in an explicit parameter list
(`template N: i32`), or in a class's parameter list
(`class Holder(template T: type)`). In a function with a template parameter,
many expressions whose meaning depends on the parameter are type-checked when
the function is called, once for each distinct template argument: member
access, method calls, conversions, and the arithmetic, bitwise, comparison, and
logical operators, including compound assignment, `++`, and `--`, are resolved
for the argument that the call supplies. Other uses of a template-dependent
value are rejected where the function is defined, fail when it is called for
an argument that would make them valid, stop the compiler, or are compiled
wrongly; the limits below include the pointer operators `*`, `->`, and `&`,
tuple element access, indexing an array, copying a struct, calls, `for` loops,
and returning a tuple.

> **Fork note (TP-1, 2026-11-02).** Since these limits were measured, the
> toolchain also resolves for each instantiation the pointer operators `*`,
> `->`, and `&`, tuple element access, indexing, struct copies, calls of a
> value whose type is a template parameter, `for` loops over a
> template-dependent range, returning a tuple, struct, or array built from a
> template parameter, destructuring a template-dependent tuple, `var y: T;`,
> member lookup into a constrained template parameter, and deduction through a
> class's arguments. The limits below that it resolved are marked resolved;
> the limits measured after TP-1 are added to the groups they belong to,
> among them `for` loops whose cursor is a tuple or a class, and returning
> some structs whose field is itself a struct or tuple, which still stop the
> compiler or are compiled wrongly.

> **Fork note (TP-2, 2026-11-16).** Since TP-2 the toolchain defers a call whose
> callee or any argument depends on a template parameter, as upstream's does,
> including a generic class applied to one, so deduction through a class's
> arguments is withdrawn again (fork work item W-396): `fn
> Get[template T: type](h: Holder(T)) -> T` is rejected at a call with
> ``cannot deduce value for generic parameter `T` ``, as on upstream's
> nightly; passing the argument explicitly, `fn Get(template T: type, h:
> Holder(T))` called as `Get(i32, h)`, runs. A `match` on a value whose type
> is a generic choice applied to a template parameter reports the scrutinee
> TODO below again (W-397). An `impl forall` with a template binding whose
> self or interface is formed from it (`impl forall [template T: type] Box(T)
> as I`) is rejected, as on the nightly (W-400).

> **Fork note (2026-12-19).** Deduction through a class's arguments works
> again (W-396, decision F-033): `fn Get[template T: type](h: Holder(T)) -> T`
> called on a `Holder(i32)` deduces `T` as `i32`, while the call that forms
> `Holder(T)` stays deferred. `impl forall [template T: type] Box(T) as I` is
> accepted and found for `Box(i32)`; the other `impl forall` forms of W-400 are
> not measured.

```carbon
import Core library "io";

class Point {
  var x: i32;
  var y: i32;
}

class Size {
  var x: i32;
  var y: i32;
  var depth: i32;
}

class Meters {
  var n: i32;
  impl as Core.ImplicitAs(i32) {
    fn Convert(self) -> i32 { return self.n; }
  }
}

// `p.x` and `p.y` are looked up in the type `T` that each call supplies,
// when the call is instantiated, not when `Sum` is defined.
fn Sum[template T: type](p: T) -> i32 {
  return p.x + p.y;
}

// The conversion and the operator are resolved per instantiation.
fn ToInt[template T: type](x: T) -> i32 {
  let n: i32 = x;
  return n + n;
}

// A deduced template parameter and an explicit one, as in the overview.
fn Convert[template T: type](source: T, template U: type) -> U {
  var converted: U = source;
  return converted;
}

// A template parameter of non-type type.
fn Scale(template N: i32, x: i32) -> i32 {
  return N * x;
}

// A class with a template parameter; its members are checked for each
// argument.
class Holder(template T: type) {
  var item: T;
  fn Get(self) -> T { return self.item; }
}

fn Run() -> i32 {
  let a: Point = {.x = 1, .y = 2};
  let b: Size = {.x = 30, .y = 40, .depth = 0};
  Core.Print(Sum(a));
  Core.Print(Sum(b));
  let m: Meters = {.n = 6};
  Core.Print(ToInt(m));
  let wide: i64 = Convert(7 as i32, i64);
  Core.Print(wide as i32);
  Core.Print(Scale(3, 14));
  let h: Holder(i32) = {.item = 8};
  Core.Print(h.Get());
  return 0;
}
```

This prints `3`, `70`, `12`, `7`, `42`, and `8`.

An instantiation that does not type-check is reported at the call, with the
reason as a note:

```carbon
class Empty {}

fn GetX[template T: type](p: T) -> i32 {
  return p.x;
}

fn Use(e: Empty) -> i32 {
  return GetX(e);
}
```

The toolchain reports ``unable to monomorphize specific `GetX(Empty)` ``, with
the note ``member name `x` not found in `Empty` ``. A checked parameter, without
`template`, is rejected at the function's definition instead, because a checked
generic's members come only from its constraint:

```carbon
fn GetX[T: type](p: T) -> i32 {
  return p.x;
}
```

This reports ``type `T` does not support qualified expressions``.

The limits of the 0.1 toolchain measured so far are listed below in five
groups. The lists are not complete; where a toolchain test shows a limit,
it is cited.

Name lookup differs from proposal 2200:

-   Member lookup into a template parameter does not consult the parameter's
    constraint. Proposal 2200 looks a name up both in the argument type and in
    the interface constraint; the toolchain looks only in the argument type, so
    a member that the type provides only through an `impl` without `extend` is
    not found (fork work item W-183). The example below shows it; declaring the
    member with `extend impl as HasArea` makes it compile. Where the type and
    the constraint give a name different meanings, the toolchain does not
    report it either: for a class with its own method `F` and an `impl as A`
    without `extend` whose `F` differs, and `x.F()` in
    `fn G[template T: A](x: T)`, proposal 2200 rejects the call when `G` is
    instantiated, but the toolchain calls the type's member.
    (Resolved by TP-1, 2026-11-02: when `G` is instantiated, the name is
    looked up in the argument type and in the constraint, and a member that
    only the constraint provides is found, as the example below shows; where
    the two give the name different meanings, the call reports
    ``unable to monomorphize specific `G(C as A)` `` with the note
    ``member name `F` names different entities in type `C` and in its
    constraint `A` ``.)
-   Proposal 2200 also gives a member access the constraint's meaning where
    the function is defined, when the constraint has the name: the toolchain
    checks such an access only when the function is called, so
    `let b: bool = x.F();` for an `F` of the constraint that returns `i32` is
    accepted in a definition that is never called, and a name that two
    interfaces of the constraint both declare is not reported as ambiguous
    there (fork work items W-260 and W-261). `T.F()` for a type parameter calls
    the constraint's `F` without comparing it with the type's own member of
    that name (W-262).

For example:

```carbon
import Core library "io";

interface HasArea {
  fn Area(self) -> i32;
}

class Square {
  var side: i32;
  impl as HasArea {
    fn Area(self) -> i32 { return self.side * self.side; }
  }
}

fn Report[template T: HasArea](s: T) -> i32 {
  return s.Area();
}

fn Run() -> i32 {
  let q: Square = {.side = 5};
  Core.Print(Report(q));
  return 0;
}
```

This prints `25`: `s.Area()` finds `Area` in the constraint `HasArea`.
(Amended by TP-1, 2026-11-02: before TP-1, the same declarations with
`fn Use(q: Square) -> i32 { return Report(q); }` in place of `Run` reported
``unable to monomorphize specific `Report(Square as HasArea)` `` with the note
``member name `Area` not found in `Square` ``.)

As the accepted design specifies, an interface constraint is satisfied only by
types that implement the interface: for a class `Circle` with an `Area` method
and no `impl`, a call `Report(c)` is rejected with
``cannot convert type `Circle` into type implementing `HasArea` ``. A
constraint on the members a type declares is a `template constraint`
([Template constraints](generics/template_constraints.md)).

Rejected where the function is defined, whatever the argument:

-   The operators `*`, `->`, and `&`, and tuple element access, on a
    template-dependent operand: for a parameter `p: T`, `*p` reports ``cannot
    dereference operand of non-pointer type `T` `` and `p.1` reports ``type `T`
    does not support tuple indexing; only tuples can be indexed that way``; for
    a member `p` of a template-dependent `x`, `x.p->n` reports ``cannot apply
    `->` operator to non-pointer type `<dependent type>` ``; and `&x.n` for a
    parameter `ref x: T` reports ``cannot take the address of non-reference
    expression`` (fork work item W-014; `generic/template/unimplemented.carbon`
    in the toolchain's check tests pins the dereference as `fail_todo`). Each
    compiles in a function without a template parameter.
    (Resolved by TP-1, 2026-11-02: each is checked when the call is
    instantiated: `Deref(&n)` returns 4 for `var n: i32 = 4`, `Next(link)`
    returns 4 for a link to a node whose `n` is 4, `Read(ref c)` returns 4 for
    a counter whose `n` is 4, and `Second(t)` on `(4, 5)` returns 5.)
-   A `var` of a template parameter's type without an initializer, `var y: T;`,
    is rejected where the function is defined with ``cannot convert type `T`
    into type implementing `Core.DefaultOrUnformed` ``, where proposal 2200
    delays impl lookup until the template argument is known; `var y: i32;`
    compiles (fork work item W-127). A method of a class with a
    template parameter is rejected the same way, as the fork note in
    [Types with template parameters](#types-with-template-parameters) shows.
    (Resolved by TP-1, 2026-11-02: `F(5 as i32)` returns 5 for the function
    whose body is `var y: T; y = x; return y;`; for a tuple argument, the
    instantiation reports that `(i32, i32)` does not implement
    `Core.DefaultOrUnformed`, as `var y: (i32, i32);` does without a template
    parameter.)
-   `partial T*` for a template parameter `T` is rejected with
    `` `partial` applied to final type `T` ``, as for a checked parameter,
    although whether the template argument is final is known only on
    instantiation (pinned as `fail_todo` by `class/partial/qualifier.carbon` in
    the toolchain's check tests).
-   A `match` on a template-dependent value, such as `match (x)` in
    `fn Kind[template T: type](x: T)`, is not supported (it reports
    ``semantics TODO: `match on unsupported scrutinee type` ``), so the
    [`match`-based rules](pattern_matching.md#templates) of pattern matching do
    not apply yet.

Failing when the function is called with an argument that would make the
code valid:

-   A postfix [`?`](error_handling.md#catching-imports-resultt-cppexception)
    that catches the exceptions of a C++ call, `Cpp.F(x)?`, when an argument of
    the call depends on a template parameter, or on a checked parameter. The
    call is chosen when the function is instantiated, where it is not known to
    be the operand of `?`, so it does not catch: for a C++ function that returns
    `int`, the instantiation reports that `i32` does not implement `Core.Try`.
    The same call with arguments that do not depend on a parameter works (pinned
    as `fail_todo` by
    `interop/cpp/exceptions/catching_in_template.carbon` in the toolchain's
    check tests).
-   A value whose type is a template parameter cannot be called: for
    `fn Apply[template G: type](h: G, x: i32) -> i32 { return h(x); }`, the call
    `Apply(Twice, 4)` reports
    ``unable to monomorphize specific `Apply(<type of Twice>)` `` with the note
    ``value of type `<type of Twice>` is not callable`` (W-014; pinned as
    `fail_todo` by `generic/template/call.carbon`).
    (Resolved by TP-1, 2026-11-02: `Apply(Twice, 4)` calls `Twice` and
    returns 8, because a function's type names the function, proposal 2875.)
-   Copying a value whose type is a template argument of struct type, and
    indexing one of array type, fail when the call is instantiated: the
    toolchain resolves them through `Core.Copy` and `Core.IndexWith`, which
    those types do not implement, although the same code with the type written
    out runs (fork work item W-192). `fn Id[template T: type](p: T) -> T` with
    the body `return p;`, called on a `{.x: i32, .y: i32}`, reports ``unable to
    monomorphize specific `Id({.x: i32, .y: i32})` `` with the note ``cannot
    access member of interface `Core.Copy` in type `{.x: i32, .y: i32}` that
    does not implement that interface``, and `a[1]` for a parameter `a: T` in a
    function `Second`, called on an `array(i32, 3)`, reports ``unable to
    monomorphize specific `Second(array(i32, 3))` `` with the note ``cannot
    access member of interface `Core.IndexWith(Core.IntLiteral)` in type
    `array(i32, 3)` that does not implement that interface``. Indexing an
    array member in a method of a class with a template parameter fails the
    same way, as the fork note in
    [Types with template parameters](#types-with-template-parameters) shows.
    (Resolved by TP-1, 2026-11-02: the copy and the index are chosen when the
    call is instantiated: `Id(s).y` returns 5 for `{.x = 4, .y = 5}`, and
    `Second(a)` on `(1, 2, 3)` returns 2.)

Stopping the compiler, or compiled wrongly:

-   A template function defined in one library and called from another stops
    the compiler during checking, as it does in the upstream nightly (W-014).
    (Changed by TP-1, 2026-11-02: the compiler no longer stops; the `import`
    of the library reports ``semantics TODO: `using a generic from another
    library whose definition is resolved for each instantiation, such as a
    template` `` when the importing file uses such a function or class, fork
    work item W-250, pinned by
    `generic/template/fail_todo_import.carbon`.)
-   A `for` loop whose range depends on a template parameter stops the
    compiler where the function is defined, whether or not the function is
    called: for example, `for (x: i32 in a)` for a parameter `a: T`, a range
    `w.a` or `Core.Range(w.n)` for a parameter `w: T`, and a range `a` for a
    parameter `a: array(i32, N)` with `template N: i32`. The same loop runs in
    a function without a template parameter, and a loop in a function with a
    template parameter whose range does not depend on the parameter, such as
    `Core.Range(3)`, runs (W-014). The upstream nightly stops the same way.
    (Resolved by TP-1, 2026-11-02: each such definition compiles, and
    `Sum(a)` on an `array(i32, 3)` holding `(1, 2, 3)` returns 6.)
-   Returning a value of some types built from a template parameter stops
    the compiler when a call is instantiated:
    `fn Dup[template T: type](x: T) -> (T, T)` with the body `return (x, x);`,
    called on an `i32`, and the same function returning `{.a: T, .b: T}` or
    `array(T, 2)`. The same functions with a checked parameter,
    `[T: Core.Copy]`, run, and the upstream nightly runs the `array(T, 2)`
    form. In a class `H(template T: type)`, a method
    `fn Both(self) -> (T, T)` that returns `(self.a, self.a)` stops the
    compiler while it lowers a call of the method (W-014).
    (Resolved by TP-1, 2026-11-02: `Dup(4 as i32)` returns `(4, 4)`,
    `Mk(5 as i32)` returns `{.a = 5, .b = 5}`, `Two(4 as i32)` returns an
    array holding 4 and 4, and `h.Both()` returns `(3, 3)` for `h.a` = 3.
    The struct forms that the limits measured after TP-1 list below are not
    resolved.)
-   A tuple value whose type is a template argument is not compiled correctly:
    on an `(i32, i32)` argument, destructuring a parameter `p: T` with
    `let (a: i32, b: i32) = p;` stops the compiler while it lowers the
    instantiation, and `fn Id[template T: type](p: T) -> T { return p; }`
    returns values other than its argument's, which differ from run to run
    (W-014). (Resolved by TP-1, 2026-11-02: `Sum(t)` on `(4, 5)` returns 9,
    and `Id` returns its argument.)
-   Measured after TP-1: returning `{.a = x}` from
    `fn F[template T: type](x: T) -> {.a: (i32, i32)}` with the body
    `return {.a = x};` stops the compiler when the call is instantiated, as
    the same function without a template parameter does where it is defined
    (fork work item W-256).
-   Measured after TP-1: a struct whose field is a struct with a single tuple
    field is compiled wrongly. `G(3 as i32)` for
    `fn G[template T: type](x: T) -> {.a: {.b: (T, T)}, .c: T}` with the body
    `return {.a = {.b = (x, x)}, .c = x};` returns values that differ from
    run to run, and so does the same function with `i32` written for `T`
    (fork work item W-256).
-   Measured after TP-1: a `for` loop whose range depends on a template
    parameter stops the compiler while it lowers a call of the function when
    the range's cursor is initialized in place, as for a range whose cursor
    is a tuple or a class; a range whose cursor is an integer, such as an
    array or a `Core.Range`, runs (fork work item W-264).
-   Measured after TP-1: a class value built in a template from a struct
    literal that leaves a field to its default initializer, such as
    `let c: C = {.a = Pair(x)};` where `Pair` is a template that returns
    `(T, T)` and `C`'s field `b` has the default `5`, stops the compiler
    during checking, and the same code
    without a template parameter stops it while it lowers the function (fork
    work items W-264 and W-265).
-   Measured after TP-1: a constant nested tuple or struct, such as
    `let t: ((i32, i32), i32) = ((1, 2), 3);`, stops the compiler while it
    verifies the generated code, with or without a template parameter, and a
    template that copies such a value reaches the same failure (fork work item
    W-263).
-   Measured after TP-1: a function with a form parameter, such as
    `fn F(template Fm: Core.Form, unused x:? Fm)` or its `generic` form, stops
    the compiler while it lowers a call (fork work item W-255).

Forms of proposal 2200 that are not implemented yet:

-   Template `let` bindings are not supported (W-031). Proposal 2200's
    `let template N:! i64 = 4;` is written `let template N: i64 = 4;` in the
    toolchain's syntax; in a function body it reports the diagnostic shown in
    [Compile-time evaluation in the 0.1 toolchain](metaprogramming.md#compile-time-evaluation-in-the-01-toolchain),
    and at file scope, where proposal 2200's own example declares it with the
    array bound `N`, it reports ``` semantics TODO: ``let` compile time
    binding outside function or interface` ```.
-   `auto`, which proposal 2200 calls a shortcut for an unnamed templated type,
    is supported only as a return type (`fn F() -> auto`) and as the whole
    type of a binding that is the whole pattern of a `let` or `var`
    declaration or of a `for` loop (`let x: auto = F();`, `var y: auto = x;`,
    `for (z: auto in a)`), which takes the type of the initializer or of the
    loop's elements. Elsewhere, such as `fn F(x: auto)`, `auto*` or a class
    field, it reports ``semantics TODO: `HandleAutoTypeLiteral` ``, and in a
    tuple pattern, such as `let (a: auto, b: i32) = (1, 2);`, or a
    `returned var`, a semantics TODO (W-039).
-   An array whose bound is a template parameter cannot be initialized from a
    list of values: `var a: array(i32, N) = (1, 2, 3);` in a function with the
    parameter `template N: i32` reports
    `cannot initialize array with dependent bound from a list of initializers`
    (pinned by `fail_todo_init_template_dependent_bound.carbon` in
    `toolchain/check/testdata/array/init_dependent_bound.carbon`). The upstream
    nightly accepts this initialization.
-   The forms of `template constraint` declarations that
    [Template constraints](generics/template_constraints.md) defers, such as
    field requirements.
-   A deduced template parameter is not computed from a class's arguments, as
    the fork note in
    [Functions with template parameters](#functions-with-template-parameters)
    shows (W-193). (Resolved by TP-1, 2026-11-02, as the fork note there
    says.) (Withdrawn by TP-2, 2026-11-16, W-396: see the TP-2 fork note there.)
    (Resolved again, 2026-12-19, W-396: see the last fork note there.)
-   An assignment through a template-dependent operand is not checked when
    the template is instantiated: assigning to a field of a `const` object
    through a `ref` parameter of template type, or to a class's `let` member,
    is accepted (fork work item W-259; pinned as `todo_fail` by
    `generic/template/operator.carbon`). A value left operand is not checked
    either and stops lowering: in `fn G[template T: type](v: T) { v[0] = 5; }`,
    and with `v[i] = 5` for `i: i64`, called with a class that implements only
    `Core.IndexWith(i64)`, the assignment is accepted and the compiler stops at
    lower.cpp:48 ("Store operand must be a pointer") (LAND-1, 2026-11-02,
    measured on PR 61's landing's install, 0.0.0-0.dev+3f229ecdf;
    fork/land/land1-plan.md D-LAND-22; W-259).
