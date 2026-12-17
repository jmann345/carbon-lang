// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/template/symbolic_arg.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/template/symbolic_arg.carbon

// C++ templates used with symbolic Carbon arguments in checked generics and
// templates: each specialization and each C++ call is formed for each
// specific. The full prelude is used so that an uninitialized `var` of a
// specialization resolves the real `Core.DefaultOrUnformed` impls.

// --- box.h

template<typename T> struct Box {
  T value;
  T Get() const { return value; }
};
template<typename T> struct Pair { T first; T second; };
template<typename T> Box<T> MakeBox(T v) { Box<T> b; b.value = v; return b; }
template<typename T> T Twice(T x) { return x + x; }
template<typename T> int SizeOfFn() { return sizeof(T); }
template<typename T> int Plain = sizeof(T) + 1;
template<template<typename> class F, typename T> struct Apply { F<T> f; };
inline int TakeInt(int x) { return x + 100; }
template<typename T> struct Static { static int Count() { return sizeof(T); } };

// --- uninitialized_var.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

//@dump-sem-ir-begin
fn F[T: type](v: T) -> T {
  var b: Cpp.Box(T);
  b.value = v;
  return b.value;
}
//@dump-sem-ir-end

fn G() -> i32 { return F(7 as i32); }

// --- nested_and_generic_class_args.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

class List(T: type) {
  var head: T;
}

fn Nested[T: type](v: T) -> T {
  var p: Cpp.Pair(Cpp.Box(T));
  p.first.value = v;
  return p.first.value;
}

fn OfGenericClass[T: type](v: T) -> T {
  var b: Cpp.Box(List(T));
  b.value = {.head = v};
  return b.value.head;
}

fn TemplateTemplate[T: type](unused v: T) {
  var unused a: Cpp.Apply(Cpp.Box, T);
}

fn G() -> i32 {
  TemplateTemplate(1 as i32);
  return Nested(14 as i32) + OfGenericClass(15 as i32);
}

// --- function_template_call.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

//@dump-sem-ir-begin
fn F[T: type](v: T) -> T {
  return Cpp.Twice(v);
}
//@dump-sem-ir-end

fn G() -> i32 { return F(21 as i32); }

// --- explicit_type_argument.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

fn Explicit[T: type](v: T) -> T {
  return Cpp.Twice(T, v);
}

fn SizeOfType[T: type](unused v: T) -> i32 {
  return Cpp.SizeOfFn(T) + Cpp.Plain(T);
}

fn G() -> i32 { return Explicit(21 as i32) + SizeOfType(1 as i64); }

// --- cpp_call_ref_argument.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''
template<typename T> void Inc(T& x) { x = x + 1; }
''';

// A C++ call with a `ref` argument of a checked generic's symbolic type, and
// of a template's: the argument is the generic's `ref` tag in each specific.
fn Checked[T: Core.Copy & Core.Destroy](x: T) -> T {
  var v: T = x;
  Cpp.Inc(ref v);
  return v;
}

fn Template[template T: Core.Copy & Core.Destroy](x: T) -> T {
  var v: T = x;
  Cpp.Inc(ref v);
  return v;
}

fn G() -> i32 { return Checked(5 as i32) + Template(6 as i32); }

// --- template_called_from_checked_generic.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

fn Store[template T: type](v: T) -> T {
  var b: Cpp.Box(T);
  b.value = v;
  return b.value;
}

fn Double[template T: type](v: T) -> T {
  return Cpp.Twice(v);
}

fn Caller[U: type](u: U) -> U {
  return Store(u);
}

fn DoubleCaller[U: type](u: U) -> U {
  return Double(u);
}

fn G() -> i32 { return Caller(31 as i32) + DoubleCaller(15 as i32); }

// --- generic_class_field.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

class Holder(T: type) {
  var b: Cpp.Box(T);
}

fn Get[T: type](h: Holder(T)) -> T {
  return h.b.value;
}

fn Make[T: type](v: T) -> T {
  var h: Holder(T) = {.b = Cpp.MakeBox(v)};
  return h.b.value;
}

fn G() -> i32 {
  var h: Holder(i32) = {.b = Cpp.MakeBox(60 as i32)};
  return Get(h) + Make(54 as i32);
}

// --- alias_of_specialization.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

// A class-scope alias of a specialization of the class's parameter, used in a
// member's signature, as a field's type and as a `var`'s type, in a checked
// generic class and in a class template; and an alias in a function's body.
class Checked(T: type) {
  alias B = Cpp.Box(T);
  var b: B;
  fn Get(b: B) -> T { return b.value; }
  fn Make(v: T) -> B {
    var b: B;
    b.value = v;
    return b;
  }
}

class Template(template T: type) {
  alias B = Cpp.Box(T);
  fn Make(v: T) -> T {
    var b: B;
    b.value = v;
    return b.value;
  }
}

fn InFunction[T: type](v: T) -> T {
  alias B = Cpp.Box(T);
  var b: B;
  b.value = v;
  return b.value;
}

fn G() -> i32 {
  var c: Checked(i32) = {.b = Cpp.MakeBox(1 as i32)};
  return c.b.value + Checked(i32).Get(Checked(i32).Make(2)) +
         Template(i32).Make(3) + InFunction(4 as i32);
}

// --- alias_of_constant_through_specific.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''
template<typename T> struct Traits { static constexpr int size = sizeof(T); };
''';

// An alias of a template-dependent C++ constant, named through a concrete
// specific from a function that is not generic, in a checked generic class and
// in a class template: the use's category is the category of the alias's value
// in that specific, a constant.
class Checked(T: type) {
  alias Size = Cpp.Traits(T).size;
}

class Template(template T: type) {
  alias Size = Cpp.Traits(T).size;
}

fn Take(n: i32) -> i32 { return n; }

//@dump-sem-ir-begin
fn G() -> i32 {
  let a: i32 = Checked(f64).Size;
  return Take(Template(i16).Size) + a;
}
//@dump-sem-ir-end

// --- nested_alias_through_specific.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''
template<typename T> struct Traits { static constexpr int size = sizeof(T); };
''';

// An alias of another class's alias of a template-dependent C++ constant,
// named through a concrete specific from a function that is not generic: the
// inner class's specific is symbolic in the outer class, and the use is the
// outer specific's constant. The inner class is a checked generic class and a
// class template.
class Inner(T: type) {
  alias Size = Cpp.Traits(T).size;
}

class Outer(T: type) {
  alias Size = Inner(T).Size;
}

class InnerTemplate(template T: type) {
  alias Size = Cpp.Traits(T).size;
}

class OuterOfTemplate(T: type) {
  alias Size = InnerTemplate(T).Size;
}

fn Take(n: i32) -> i32 { return n; }

//@dump-sem-ir-begin
fn G() -> i32 {
  let a: i32 = Outer(i64).Size;
  return Take(OuterOfTemplate(i16).Size) + a;
}
//@dump-sem-ir-end

// --- class_template_alias_through_symbolic_specific.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

// A class template's alias of a specialization, named through the class's
// specific for a checked generic's `U`, and a checked class's alias of another
// class's alias of a specialization: each `var` without an initializer is
// looked up for each specific, not where `G` is defined.
class C(template T: type) {
  alias B = Cpp.Box(T);
}

fn G[U: type](u: U) -> U {
  var b: C(U).B;
  b.value = u;
  return b.value;
}

class Inner(T: type) {
  alias B = Cpp.Box(T);
}

class Outer(T: type) {
  alias B = Inner(T).B;
}

fn H() -> i32 {
  var b: Outer(i32).B;
  b.value = 5;
  return G(4 as i32) + b.value;
}

// --- member_missing_uncalled.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

// Never instantiated, so never diagnosed, as a template's body is not.
fn F[T: type](v: T) -> T {
  var b: Cpp.Box(T);
  b.value = v;
  return b.nope;
}

// --- copy_into_specialization_uncalled.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

// Storing a `T` in the specialization copies it, which needs `T` to be
// copyable; that is checked on instantiation, as the store is, so a body that
// is never instantiated is not diagnosed.
fn F[T: type](v: T) -> Cpp.Box(T) {
  var b: Cpp.Box(T);
  b.value = v;
  return b;
}

// --- fail_member_missing_on_instantiation.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

fn F[T: type](v: T) -> T {
  var b: Cpp.Box(T);
  b.value = v;
  return b.nope;
}

// CHECK:STDERR:        ╭─┤ fail_member_missing_on_instantiation.carbon:[[@LINE+12]]:24
// CHECK:STDERR:        │   return b.nope;
// CHECK:STDERR:        ·          ───┬──
// CHECK:STDERR:        ·             ╰──┤ member name `nope` not found in `Cpp.Box`
// CHECK:STDERR:        ·                │ [MemberNameNotFoundInInstScope]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn G() -> i32 { return F(1 as i32); }
// CHECK:STDERR:        ·                        ┳
// CHECK:STDERR:        ·                        ┗━━┫ error: unable to monomorphize specific `F(i32)`
// CHECK:STDERR:        ·                           ┃        [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn G() -> i32 { return F(1 as i32); }

// --- fail_copy_into_specialization_on_instantiation.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

class NoCopy {
  var x: i32;
}

fn F[T: type](v: T) -> Cpp.Box(T) {
  var b: Cpp.Box(T);
  b.value = v;
  return b;
}

// CHECK:STDERR:        ╭─┤ fail_copy_into_specialization_on_instantiation.carbon:[[@LINE+30]]:24
// CHECK:STDERR:        │   b.value = v;
// CHECK:STDERR:        ·             ┬
// CHECK:STDERR:        ·             ╰──┤ cannot copy value of type `NoCopy` [CopyOfUncopyableType]
// CHECK:STDERR:        ·             ╰────┤ type `NoCopy` does not implement interface `Core.Copy`
// CHECK:STDERR:        ·                  │ [MissingImplInMemberAccessInContext]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn G() -> i32 { return F({.x = 8} as NoCopy).value.x; }
// CHECK:STDERR:        ·                        ┳
// CHECK:STDERR:        ·                        ┗━━┫ error: unable to monomorphize specific `F(NoCopy)`
// CHECK:STDERR:        ·                           ┃        [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── included from: fail_cpp_error_on_instantiation.carbon [InCppInclude]
// CHECK:STDERR:        ├─┤ ./box.h:8:46
// CHECK:STDERR: ->     │ template<typename T> T Twice(T x) { return x + x; }
// CHECK:STDERR:        ·                        ┬                   ─ ┳ ─
// CHECK:STDERR:        ·                        │                     ┗━━┫ error: invalid operands to
// CHECK:STDERR:        ·                        │                        ┃        binary expression
// CHECK:STDERR:        ·                        │                        ┃        ('Carbon::Main::Point'
// CHECK:STDERR:        ·                        │                        ┃        and
// CHECK:STDERR:        ·                        │                        ┃        'Carbon::Main::Point')
// CHECK:STDERR:        ·                        │                        ┃        [CppInteropParseError]
// CHECK:STDERR:        ·                        ╰──────────────────────────┤ in instantiation of function
// CHECK:STDERR:        ·                                                   │ template specialization
// CHECK:STDERR:        ·                                                   │ 'Twice<Carbon::Main::Point>'
// CHECK:STDERR:        ·                                                   │ requested here
// CHECK:STDERR:        ·                                                   │ [CppInteropParseNote]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn G() -> i32 { return F({.x = 8} as NoCopy).value.x; }

// --- fail_cpp_error_on_instantiation.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

class Point {
  var x: i32;
}

fn F[T: type](v: T) -> T {
  return Cpp.Twice(v);
}

fn G() -> i32 { return F({.x = 1} as Point).x; }

// --- fail_copy_symbolic_value_in_definition.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

// The checked generic's own rules still apply where it is defined: `T` has no
// `Core.Copy` or `Core.Destroy`, whatever initializes the `var`.
fn F[T: type](v: T) -> T {
  var r: T = Cpp.Twice(v);
  // CHECK:STDERR:        ╭─┤ fail_copy_symbolic_value_in_definition.carbon:[[@LINE+21]]:10
  // CHECK:STDERR: ->     │   return r;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: cannot copy value of type `T` [CopyOfUncopyableType]
  // CHECK:STDERR:        ·          ╰────┤ type `T` does not implement interface `Core.Copy`
  // CHECK:STDERR:        ·               │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_copy_symbolic_value_in_definition.carbon:[[@LINE-9]]:3
  // CHECK:STDERR: ->     │   var r: T = Cpp.Twice(v);
  // CHECK:STDERR:        ·   ━━━━┳━━━
  // CHECK:STDERR:        ·       ┗━━┫ error: cannot convert type `T` into type implementing `Core.Destroy`
  // CHECK:STDERR:        ·          ┃        [ConversionFailureTypeToFacet]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ {{.*}}/prelude/destroy.carbon
  // CHECK:STDERR:        │ fn SelfDestruct[T: Destroy](ref t: T) {
  // CHECK:STDERR:        · ───────────────────┬───────────────────
  // CHECK:STDERR:        ·                    ╰──┤ while deducing parameters of generic declared here
  // CHECK:STDERR:        ·                       │ [DeductionGenericHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return r;
}

// --- fail_symbolic_value_cpp_call_in_definition.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

// A symbolic value of a concrete type maps to C++ where the generic is
// defined, so the call is resolved there and its error reported there, as on
// a function that is never instantiated.
fn F(generic N: i32) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_symbolic_value_cpp_call_in_definition.carbon:[[@LINE+15]]:10
  // CHECK:STDERR: ->     │   return Cpp.TakeInt(N, N);
  // CHECK:STDERR:        ·          ━━━━━┳━━━━━
  // CHECK:STDERR:        ·               ┗━━┫ error: no matching function for call to 'TakeInt'
  // CHECK:STDERR:        ·                  ┃        [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ ./box.h
  // CHECK:STDERR:        │ inline int TakeInt(int x) { return x + 100; }
  // CHECK:STDERR:        ·            ┬       ┬────
  // CHECK:STDERR:        ·            ╰──────────┤ candidate function not viable [CppInteropParseNote]
  // CHECK:STDERR:        ·                    ╰────┤ requires single argument 'x', but 2 arguments were
  // CHECK:STDERR:        ·                         │ provided
  // CHECK:STDERR:        ·                         │ [CppInteropParseNoteReason]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Cpp.TakeInt(N, N);
}

// --- cpp_result_contagion_uncalled.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

fn G(n: i32) -> i32 { return n; }

// The result of a C++ call deferred to each specific has no type where `F`
// is defined, so the Carbon operations on it are checked on instantiation
// too; this one is never instantiated and not diagnosed.
fn F[T: type](x: T) -> i32 {
  let b: bool = G(Cpp.TakeInt(Cpp.Twice(x)));
  return if b then 1 else 0;
}

// --- fail_cpp_result_contagion_on_instantiation.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

fn G(n: i32) -> i32 { return n; }

fn F[T: type](x: T) -> i32 {
  let b: bool = G(Cpp.TakeInt(Cpp.Twice(x)));
  return if b then 1 else 0;
}

// CHECK:STDERR:        ╭─┤ fail_cpp_result_contagion_on_instantiation.carbon:[[@LINE+16]]:24
// CHECK:STDERR:        │   let b: bool = G(Cpp.TakeInt(Cpp.Twice(x)));
// CHECK:STDERR:        ·                 ┬───────────────────────────
// CHECK:STDERR:        ·                 ╰──┤ cannot implicitly convert expression of type `i32` to
// CHECK:STDERR:        ·                 │  │ `bool`
// CHECK:STDERR:        ·                 │  │ [ConversionFailure]
// CHECK:STDERR:        ·                 ╰────┤ type `i32` does not implement interface
// CHECK:STDERR:        ·                      │ `Core.ImplicitAs(bool)`
// CHECK:STDERR:        ·                      │ [MissingImplInMemberAccessInContext]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn H() -> i32 { return F(1 as i32); }
// CHECK:STDERR:        ·                        ┳
// CHECK:STDERR:        ·                        ┗━━┫ error: unable to monomorphize specific `F(i32)`
// CHECK:STDERR:        ·                           ┃        [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn H() -> i32 { return F(1 as i32); }

// --- fail_alias_of_template_call_on_instantiation.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

// An alias's template-dependent value is checked for each specific, as an
// alias's value is where it is known: a call to a C++ function that is not
// `constexpr` is a runtime value, so the alias is diagnosed on instantiation,
// in a checked generic class and in a class template, used or not.
class Checked(T: type) {
  alias N = Cpp.Static(T).Count();
  fn F() -> i32 { return N; }
}

class Template(template T: type) {
  alias N = Cpp.Static(T).Count();
}

fn G() -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_alias_of_template_call_on_instantiation.carbon:[[@LINE+13]]:17
  // CHECK:STDERR:        │   alias N = Cpp.Static(T).Count();
  // CHECK:STDERR:        ·             ──────────┬──────────
  // CHECK:STDERR:        ·                       ╰──┤ alias refers to a runtime value
  // CHECK:STDERR:        ·                          │ [AliasRequiresConstantValue]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   var unused t: Template(i32) = {};
  // CHECK:STDERR:        ·                 ┳━━━━━━━━━━━━
  // CHECK:STDERR:        ·                 ┗━━┫ error: binding pattern has incomplete type `Template(i32)`
  // CHECK:STDERR:        ·                    ┃        in name binding declaration
  // CHECK:STDERR:        ·                    ┃        [IncompleteTypeInBindingDecl]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused t: Template(i32) = {};
  // CHECK:STDERR:        ╭─┤ fail_alias_of_template_call_on_instantiation.carbon:[[@LINE+24]]:10
  // CHECK:STDERR:        │   alias N = Cpp.Static(T).Count();
  // CHECK:STDERR:        ·             ──────────┬──────────
  // CHECK:STDERR:        ·                       ╰──┤ alias refers to a runtime value
  // CHECK:STDERR:        ·                          │ [AliasRequiresConstantValue]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Checked(i32).F();
  // CHECK:STDERR:        ·          ━━━━━━━┳━━━━━━
  // CHECK:STDERR:        ·                 ┗━━┫ error: member access into incomplete class `Checked(i32)`
  // CHECK:STDERR:        ·                    ┃        [QualifiedExprInIncompleteClassScope]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_alias_of_template_call_on_instantiation.carbon:[[@LINE+12]]:10
  // CHECK:STDERR:        │   fn F() -> i32 { return N; }
  // CHECK:STDERR:        ·                          ┬
  // CHECK:STDERR:        ·                          ╰──┤ alias refers to a runtime value
  // CHECK:STDERR:        ·                             │ [AliasRequiresConstantValue]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Checked(i32).F();
  // CHECK:STDERR:        ·          ━━━━━━━┳━━━━━━
  // CHECK:STDERR:        ·                 ┗━━┫ error: unable to monomorphize specific `F()`
  // CHECK:STDERR:        ·                    ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Checked(i32).F();
}

// --- fail_todo_form_dependent_arg.carbon

library "[[@TEST_NAME]]";

import Core library "prelude/types/form";
import Cpp library "box.h";

fn F(generic Fm: Core.Form, x:? Fm) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_todo_form_dependent_arg.carbon:[[@LINE+8]]:22
  // CHECK:STDERR: ->     │   return Cpp.TakeInt(x);
  // CHECK:STDERR:        ·                      ┳
  // CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━┛
  // CHECK:STDERR:        · ┃ error: semantics TODO: `Support passing form-dependent args to C++ functions.`
  // CHECK:STDERR:        · ┃        [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Cpp.TakeInt(x);
}

// --- fail_todo_struct_arg.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

fn F[T: type](v: T) -> T {
  var b: Cpp.Box(T);
  b.value = v;
  return b.value;
}

fn G() -> i32 {
  let s: {.a: i32} = {.a = 46};
  // CHECK:STDERR:        ╭─┤ fail_todo_struct_arg.carbon:[[@LINE+11]]:10
  // CHECK:STDERR: ->     │   return F(s).a;
  // CHECK:STDERR:        ·          ┳
  // CHECK:STDERR:        ·          ┗━━┫ error: unable to monomorphize specific `F({.a: i32})`
  // CHECK:STDERR:        ·             ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        ├─┤ fail_todo_struct_arg.carbon
  // CHECK:STDERR:        · ╰──┤ semantics TODO: `unsupported type used as template argument`
  // CHECK:STDERR:        ·    │ [SemanticsTodo]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return F(s).a;
}

// --- fail_todo_template_template_carbon_generic.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

class List(T: type) {
  var head: T;
}

fn G() {
  // CHECK:STDERR:        ╭─┤ fail_todo_template_template_carbon_generic.carbon:[[@LINE+9]]:27
  // CHECK:STDERR: ->     │   var unused a: Cpp.Apply(List, i32);
  // CHECK:STDERR:        ·                           ┳
  // CHECK:STDERR:        ·                           ┗━━┫ error: template argument for template template
  // CHECK:STDERR:        ·                              ┃        parameter must be a class template or type
  // CHECK:STDERR:        ·                              ┃        alias template
  // CHECK:STDERR:        ·                              ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var unused a: Cpp.Apply(List, i32);
}

// --- fail_todo_deduce_through_specialization.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

fn Get[T: type](b: Cpp.Box(T)) -> T {
  return b.value;
}

// CHECK:STDERR:        ╭─┤ fail_todo_deduce_through_specialization.carbon:[[@LINE+12]]:24
// CHECK:STDERR:        │ fn Get[T: type](b: Cpp.Box(T)) -> T {
// CHECK:STDERR:        · ──────────────────┬──────────────────
// CHECK:STDERR:        ·                   ╰──┤ while deducing parameters of generic declared here
// CHECK:STDERR:        ·                      │ [DeductionGenericHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn G() -> i32 { return Get(Cpp.MakeBox(50 as i32)); }
// CHECK:STDERR:        ·                        ┳━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·                        ┗━━┫ error: cannot deduce value for generic parameter `T`
// CHECK:STDERR:        ·                           ┃        [DeductionIncomplete]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn G() -> i32 { return Get(Cpp.MakeBox(50 as i32)); }

// --- fail_todo_impl_forall_specialization.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

interface Size {
  fn Get(self) -> i32;
}

// `T` cannot be deduced through `Box<T>`, so the impl's parameter is
// not used in a way that identifies it.
// CHECK:STDERR:        ╭─┤ fail_todo_impl_forall_specialization.carbon:[[@LINE+7]]:13
// CHECK:STDERR: ->     │ impl forall [T: type] Cpp.Box(T) as Size {
// CHECK:STDERR:        ·             ━━━━┳━━━━
// CHECK:STDERR:        ·                 ┗━━┫ error: `impl` with unused generic binding
// CHECK:STDERR:        ·                    ┃        [ImplUnusedBinding]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
impl forall [T: type] Cpp.Box(T) as Size {
  fn Get(self) -> i32 { return self.value * 0 + 5; }
}

// --- fail_todo_choice_payload_specialization.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

choice Holder(T: type) {
  Full(b: Cpp.Box(T)),
  Empty
}

fn F[T: type](unused v: T) -> i32 {
  let unused h: Holder(T) = Holder(T).Empty;
  return 2;
}

// CHECK:STDERR:        ╭─┤ fail_todo_choice_payload_specialization.carbon:[[@LINE+32]]:24
// CHECK:STDERR:        │ choice Holder(T: type) {
// CHECK:STDERR:        · ┬───────────────────────
// CHECK:STDERR:        · ╰──┤ choice alternative payload type `Cpp.Box` is not trivially copyable and
// CHECK:STDERR:        ·    │ destructible in this specific
// CHECK:STDERR:        ·    │ [ChoicePayloadNotTrivialInSpecific]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   let unused h: Holder(T) = Holder(T).Empty;
// CHECK:STDERR:        ·                 ────┬────
// CHECK:STDERR:        ·                     ╰──┤ `Holder(T)` evaluates to incomplete type `Holder(i32)`
// CHECK:STDERR:        ·                        │ [IncompleteTypeInMonomorphization]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn G() -> i32 { return F(1 as i32); }
// CHECK:STDERR:        ·                        ┳
// CHECK:STDERR:        ·                        ┗━━┫ error: unable to monomorphize specific `F(i32)`
// CHECK:STDERR:        ·                           ┃        [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_todo_choice_payload_specialization.carbon:[[@LINE+14]]:24
// CHECK:STDERR:        │   let unused h: Holder(T) = Holder(T).Empty;
// CHECK:STDERR:        ·                             ┬──────────────
// CHECK:STDERR:        ·                             ╰──┤ choice alternative payload type `Cpp.Box` is
// CHECK:STDERR:        ·                                │ not trivially copyable and destructible in this
// CHECK:STDERR:        ·                                │ specific
// CHECK:STDERR:        ·                                │ [ChoicePayloadNotTrivialInSpecific]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn G() -> i32 { return F(1 as i32); }
// CHECK:STDERR:        ·                        ┳
// CHECK:STDERR:        ·                        ┗━━┫ error: unable to monomorphize specific `F(i32)`
// CHECK:STDERR:        ·                           ┃        [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn G() -> i32 { return F(1 as i32); }

// --- fail_todo_member_through_constraint.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

interface Show {
  fn Get(self) -> i32;
}

class S {
  var v: i32;
  impl as Show {
    fn Get(self) -> i32 { return self.v; }
  }
  impl as Core.Copy {
    fn Op(self) -> Self { return {.v = self.v}; }
  }
}

fn Direct[T: Show](v: T) -> i32 {
  return v.Get();
}

fn Compound[T: Show](v: T) -> i32 {
  var b: Cpp.Box(T);
  b.value = v;
  return b.value.(Show.Get)();
}

fn Simple[T: Show](v: T) -> i32 {
  var b: Cpp.Box(T);
  b.value = v;
  return b.value.Get();
}

fn G() -> i32 {
  let s: S = {.v = 49};
  // CHECK:STDERR:        ╭─┤ fail_todo_member_through_constraint.carbon:[[@LINE+13]]:36
  // CHECK:STDERR:        │   return b.value.Get();
  // CHECK:STDERR:        ·          ─────┬─────
  // CHECK:STDERR:        ·               ╰──┤ member name `Get` not found in `S`
  // CHECK:STDERR:        ·                  │ [MemberNameNotFoundInInstScope]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   return Direct(s) + Compound(s) + Simple(s);
  // CHECK:STDERR:        ·                                    ┳━━━━━
  // CHECK:STDERR:        ·                                    ┗━━┫ error: unable to monomorphize specific
  // CHECK:STDERR:        ·                                       ┃        `Simple(S as Show)`
  // CHECK:STDERR:        ·                                       ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Direct(s) + Compound(s) + Simple(s);
}

// --- fail_todo_returned_var_specialization.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

// A `returned var` of a specialization: the return type's `Cpp.Box(T)` and the
// variable's are two actions whose types differ where `F` is defined.
fn F[template T: type](v: T) -> Cpp.Box(T) {
  // CHECK:STDERR:        ╭─┤ fail_todo_returned_var_specialization.carbon:[[@LINE+13]]:19
  // CHECK:STDERR:        │ fn F[template T: type](v: T) -> Cpp.Box(T) {
  // CHECK:STDERR:        ·                                 ─────┬────
  // CHECK:STDERR:        ·                                      ╰──┤ return type of function is `Box(T)`
  // CHECK:STDERR:        ·                                         │ [ReturnTypeHereNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   returned var r: Cpp.Box(T) = Cpp.MakeBox(v);
  // CHECK:STDERR:        ·                   ┳━━━━━━━━━
  // CHECK:STDERR:        ·                   ┗━━┫ error: type `Box(T)` of `returned var` does not match
  // CHECK:STDERR:        ·                      ┃        return type of enclosing function
  // CHECK:STDERR:        ·                      ┃        [ReturnedVarWrongType]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  returned var r: Cpp.Box(T) = Cpp.MakeBox(v);
  return var;
}

fn G() -> i32 { return F(9 as i32).value; }


// --- fail_pack_expansion_cpp_call_in_definition.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

// A C++ function has no pack expansion parameter, so the call is diagnosed
// where the generic is defined, as for a non-generic callee (VA-1's D-VA-5).
fn F(... each x: i32) -> i32 {
  // CHECK:STDERR:        ╭─┤ fail_pack_expansion_cpp_call_in_definition.carbon:[[@LINE+8]]:22
  // CHECK:STDERR: ->     │   return Cpp.TakeInt(... each x);
  // CHECK:STDERR:        ·                      ┳━━━━━━━━━
  // CHECK:STDERR:        ·                      ┗━━┫ error: pack expansion argument is not matched by a
  // CHECK:STDERR:        ·                         ┃        pack expansion parameter
  // CHECK:STDERR:        ·                         ┃        [PackExpansionArgWithoutPackParam]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return Cpp.TakeInt(... each x);
}

// CHECK:STDOUT: --- uninitialized_var.carbon = $uninitialized_var
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.9a587c.1: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %pattern_type.51d1c4.1: type = pattern_type %T.67d [symbolic]
// CHECK:STDOUT:   %v.param_patt.4a6: %pattern_type.51d1c4.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %v.patt.0d3: %pattern_type.51d1c4.1 = wrapper_binding_pattern v, %v.param_patt.4a6 [symbolic]
// CHECK:STDOUT:   %.184347.1: Core.Form = init_form %T.67d [symbolic]
// CHECK:STDOUT:   %return.param_patt.41d2d9.1: %pattern_type.51d1c4.1 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.b39: %pattern_type.51d1c4.1 = return_slot_pattern %return.param_patt.41d2d9.1, %T.67d [symbolic]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.9443dd.1: <witness> = require_complete_type %T.67d [symbolic]
// CHECK:STDOUT:   %Box.type: type = cpp_type_template_type Box [concrete]
// CHECK:STDOUT:   %Box.template: %Box.type = struct_value () [concrete]
// CHECK:STDOUT:   %.a92: type = template_inst %T.67d [template]
// CHECK:STDOUT:   %.218: type = type_of_inst @F.%.loc8_19.6 [template]
// CHECK:STDOUT:   %.55c: %.218 = splice_inst @F.%.loc8_19.6 [template]
// CHECK:STDOUT:   %.537: type = splice_inst @F.%.loc8_19.9 [template]
// CHECK:STDOUT:   %require_complete.cb0: <witness> = require_complete_type %.537 [template]
// CHECK:STDOUT:   %pattern_type.fcb8: type = pattern_type %.537 [template]
// CHECK:STDOUT:   %b.patt.ef6: %pattern_type.fcb8 = ref_binding_pattern b [template]
// CHECK:STDOUT:   %b.var_patt.20b: %pattern_type.fcb8 = var_pattern %b.patt.ef6 [template]
// CHECK:STDOUT:   %DefaultOrUnformed.type: type = facet_type <@DefaultOrUnformed> [concrete]
// CHECK:STDOUT:   %Self.935: %DefaultOrUnformed.type = symbolic_binding Self, 0 [symbolic]
// CHECK:STDOUT:   %DefaultOrUnformed.WithSelf.Op.type.8ac: type = fn_type @DefaultOrUnformed.WithSelf.Op, @DefaultOrUnformed.WithSelf(%Self.935) [symbolic]
// CHECK:STDOUT:   %DefaultOrUnformed.WithSelf.Op.b27: %DefaultOrUnformed.WithSelf.Op.type.8ac = struct_value () [symbolic]
// CHECK:STDOUT:   %DefaultOrUnformed.lookup_impl_witness: <witness> = lookup_impl_witness %.537, @DefaultOrUnformed [template]
// CHECK:STDOUT:   %DefaultOrUnformed.facet.67e: %DefaultOrUnformed.type = facet_value %.537, (%DefaultOrUnformed.lookup_impl_witness) [template]
// CHECK:STDOUT:   %.77d: type = type_of_inst @F.%.loc8_20.6 [template]
// CHECK:STDOUT:   %.984: %.77d = splice_inst @F.%.loc8_20.6 [template]
// CHECK:STDOUT:   %.b48: type = type_of_inst @F.%.loc8_20.9 [template]
// CHECK:STDOUT:   %.e18: %.b48 = splice_inst @F.%.loc8_20.9 [template]
// CHECK:STDOUT:   %tuple.type.f7a: type = tuple_type (<instruction>) [concrete]
// CHECK:STDOUT:   %.5d6: %.537 = splice_inst @F.%tuple.elem0.loc8 [template]
// CHECK:STDOUT:   %.b276ea.1: type = type_of_inst @F.%.loc9_4.3 [template]
// CHECK:STDOUT:   %.06fc86.1: %.b276ea.1 = splice_inst @F.%.loc9_4.3 [template]
// CHECK:STDOUT:   %.1db: type = type_of_inst @F.%tuple.elem0.loc9 [template]
// CHECK:STDOUT:   %.f42: %.1db = splice_inst @F.%tuple.elem0.loc9 [template]
// CHECK:STDOUT:   %require_complete.2fe: <witness> = require_complete_type %.1db [template]
// CHECK:STDOUT:   %.9b7: %.1db = splice_inst @F.%.loc9_11.8 [template]
// CHECK:STDOUT:   %.4d6: %empty_tuple.type = splice_inst @F.%.loc9_11.10 [template]
// CHECK:STDOUT:   %.b276ea.2: type = type_of_inst @F.%.loc10_11.3 [template]
// CHECK:STDOUT:   %.06fc86.2: %.b276ea.2 = splice_inst @F.%.loc10_11.3 [template]
// CHECK:STDOUT:   %.38e: %T.67d = splice_inst @F.%tuple.elem0.loc10 [template]
// CHECK:STDOUT:   %.eb9: %empty_tuple.type = splice_inst @F.%.loc10_17.5 [template]
// CHECK:STDOUT:   %SelfDestruct.type: type = fn_type @SelfDestruct [concrete]
// CHECK:STDOUT:   %SelfDestruct: %SelfDestruct.type = struct_value () [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %.9da: type = type_of_inst @F.%.loc8_3.6 [template]
// CHECK:STDOUT:   %.4be: %.9da = splice_inst @F.%.loc8_3.6 [template]
// CHECK:STDOUT:   %.a8b: %empty_tuple.type = splice_inst @F.%.loc8_19.11 [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %v.param_patt.9d4: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %v.patt.58a: %pattern_type.d94 = wrapper_binding_pattern v, %v.param_patt.9d4 [concrete]
// CHECK:STDOUT:   %Box: type = class_type @Box [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.3e8: type = splice_block imports.%Box.decl [concrete = %Box] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.0a5: type = splice_block %Box [concrete = %Box] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Box.elem: type = unbound_element_type %Box, %i32 [concrete]
// CHECK:STDOUT:   %.7b3: type = custom_layout_type {size=4, align=4, .value@0: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.5f5: <witness> = complete_type_witness %.7b3 [concrete]
// CHECK:STDOUT:   %pattern_type.070: type = pattern_type %Box [concrete]
// CHECK:STDOUT:   %b.patt.257: %pattern_type.070 = ref_binding_pattern b [concrete]
// CHECK:STDOUT:   %b.var_patt.12d: %pattern_type.070 = var_pattern %b.patt.257 [concrete]
// CHECK:STDOUT:   %Default.type: type = facet_type <@Default> [concrete]
// CHECK:STDOUT:   %T.b09: %Default.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DefaultOrUnformed.impl.Op.type.4da: type = fn_type @T.as_type.as.DefaultOrUnformed.impl.Op.1, @T.as_type.as.DefaultOrUnformed.impl.9f9(%T.b09) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DefaultOrUnformed.impl.Op.79f: %T.as_type.as.DefaultOrUnformed.impl.Op.type.4da = struct_value () [symbolic]
// CHECK:STDOUT:   %Box.Op.type: type = fn_type @Box.Op [concrete]
// CHECK:STDOUT:   %Box.Op: %Box.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.9b4: <witness> = custom_witness (%Box.Op), @Default [concrete]
// CHECK:STDOUT:   %Default.facet.215: %Default.type = facet_value %Box, (%custom_witness.9b4) [concrete]
// CHECK:STDOUT:   %DefaultOrUnformed.impl_witness.993: <witness> = impl_witness imports.%DefaultOrUnformed.impl_witness_table.162, @T.as_type.as.DefaultOrUnformed.impl.9f9(%Default.facet.215) [concrete]
// CHECK:STDOUT:   %DefaultOrUnformed.facet.166: %DefaultOrUnformed.type = facet_value %Box, (%DefaultOrUnformed.impl_witness.993) [concrete]
// CHECK:STDOUT:   %DefaultOrUnformed.WithSelf.Op.type.711: type = fn_type @DefaultOrUnformed.WithSelf.Op, @DefaultOrUnformed.WithSelf(%DefaultOrUnformed.facet.166) [concrete]
// CHECK:STDOUT:   %DefaultOrUnformed.assoc_type: type = assoc_entity_type @DefaultOrUnformed [concrete]
// CHECK:STDOUT:   %assoc0.fd1: %DefaultOrUnformed.assoc_type = assoc_entity element0, imports.%Core.import_ref.c82 [concrete]
// CHECK:STDOUT:   %.cad: type = fn_type_with_self_type %DefaultOrUnformed.WithSelf.Op.type.711, %DefaultOrUnformed.facet.166 [concrete]
// CHECK:STDOUT:   %T.as_type.as.DefaultOrUnformed.impl.Op.type.87c: type = fn_type @T.as_type.as.DefaultOrUnformed.impl.Op.1, @T.as_type.as.DefaultOrUnformed.impl.9f9(%Default.facet.215) [concrete]
// CHECK:STDOUT:   %T.as_type.as.DefaultOrUnformed.impl.Op.8db: %T.as_type.as.DefaultOrUnformed.impl.Op.type.87c = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.1a1: %.cad = splice_block %impl.elem0.aca [concrete = %T.as_type.as.DefaultOrUnformed.impl.Op.8db] {
// CHECK:STDOUT:       %as_type.f61: type = facet_access_type %DefaultOrUnformed.facet.166 [concrete = %Box]
// CHECK:STDOUT:       %.298: type = converted %DefaultOrUnformed.facet.166, %as_type.f61 [concrete = %Box]
// CHECK:STDOUT:       %Op.ref: %DefaultOrUnformed.assoc_type = name_ref Op, imports.%Core.import_ref.654 [concrete = %assoc0.fd1]
// CHECK:STDOUT:       %impl.elem0.aca: %.cad = impl_witness_access %DefaultOrUnformed.impl_witness.993, element0 [concrete = %T.as_type.as.DefaultOrUnformed.impl.Op.8db]
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.000: init %Box = splice_block %T.as_type.as.DefaultOrUnformed.impl.Op.call {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %.3b4076.2: ref %Box = specific_inst @F.%b.var, @F(%i32)
// CHECK:STDOUT:       %T.as_type.as.DefaultOrUnformed.impl.Op.call: init %Box to %.3b4076.2 = call %T.as_type.as.DefaultOrUnformed.impl.Op.specific_fn.0ae261.2()
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.5c7: init %Box = splice_block %.000 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple.24243e.1: %tuple.type.f7a = tuple_value (%inst.splice_block.426619.5) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.5cf7ed.1: ref %i32 = splice_block %.08abf6.2 {
// CHECK:STDOUT:       %.1877f8.2: ref %Box = specific_inst @F.%b.ref.loc9, @F(%i32)
// CHECK:STDOUT:       %value.ref.5c61c3.2: %Box.elem = name_ref value, @Box.%field_decl [concrete = @Box.%field_decl]
// CHECK:STDOUT:       %.08abf6.2: ref %i32 = class_element_access %.1877f8.2, element0
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %AssignWith.type.3ba: type = facet_type <@AssignWith, @AssignWith(%i32)> [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.ff6: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.2d9(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.4b3: %Int.as.AssignWith.impl.Op.type.ff6 = struct_value () [symbolic]
// CHECK:STDOUT:   %AssignWith.impl_witness.422: <witness> = impl_witness imports.%AssignWith.impl_witness_table.802, @Int.as.AssignWith.impl.2d9(%int_32) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.17c: %AssignWith.type.3ba = facet_value %i32, (%AssignWith.impl_witness.422) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.d8c: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%i32, %AssignWith.facet.17c) [concrete]
// CHECK:STDOUT:   %.529: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.d8c, %AssignWith.facet.17c [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.bc6: type = fn_type @Int.as.AssignWith.impl.Op.1, @Int.as.AssignWith.impl.2d9(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.573: %Int.as.AssignWith.impl.Op.type.bc6 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.c40: <specific function> = specific_function %Int.as.AssignWith.impl.Op.573, @Int.as.AssignWith.impl.Op.1(%int_32) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.9f6: init %empty_tuple.type = splice_block %Int.as.AssignWith.impl.Op.call {
// CHECK:STDOUT:       %.88f: %i32 = specific_inst @F.%v.ref, @F(%i32)
// CHECK:STDOUT:       %impl.elem0.76f: %.529 = impl_witness_access %AssignWith.impl_witness.422, element0 [concrete = %Int.as.AssignWith.impl.Op.573]
// CHECK:STDOUT:       %bound_method.370: <bound method> = bound_method %.5cf7ed.1, %impl.elem0.76f
// CHECK:STDOUT:       %specific_fn.16d: <specific function> = specific_function %impl.elem0.76f, @Int.as.AssignWith.impl.Op.1(%int_32) [concrete = %Int.as.AssignWith.impl.Op.specific_fn.c40]
// CHECK:STDOUT:       %bound_method.b6f: <bound method> = bound_method %.5cf7ed.1, %specific_fn.16d
// CHECK:STDOUT:       %Int.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.b6f(%.5cf7ed.1, %.88f)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple.24243e.2: %tuple.type.f7a = tuple_value (%inst.splice_block.426619.7) [concrete]
// CHECK:STDOUT:   %complete_type.782: <witness> = complete_type_witness %empty_tuple.type [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ac6: init %empty_tuple.type = splice_block %.9f6 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.9: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.10: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.5cf7ed.2: ref %i32 = splice_block %.08abf6.1 {
// CHECK:STDOUT:       %.1877f8.1: ref %Box = specific_inst @F.%b.ref.loc10, @F(%i32)
// CHECK:STDOUT:       %value.ref.5c61c3.1: %Box.elem = name_ref value, @Box.%field_decl [concrete = @Box.%field_decl]
// CHECK:STDOUT:       %.08abf6.1: ref %i32 = class_element_access %.1877f8.1, element0
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.a1d: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.3c1: %Int.as.Copy.impl.Op.type.a1d = struct_value () [symbolic]
// CHECK:STDOUT:   %Copy.impl_witness.8af: <witness> = impl_witness imports.%Copy.impl_witness_table.f44, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Copy.facet: %Copy.type = facet_value %i32, (%Copy.impl_witness.8af) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.f76: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet) [concrete]
// CHECK:STDOUT:   %.2b9: type = fn_type_with_self_type %Copy.WithSelf.Op.type.f76, %Copy.facet [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.type.648: type = fn_type @Int.as.Copy.impl.Op, @Int.as.Copy.impl(%int_32) [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.cae: %Int.as.Copy.impl.Op.type.648 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.Copy.impl.Op.specific_fn: <specific function> = specific_function %Int.as.Copy.impl.Op.cae, @Int.as.Copy.impl.Op(%int_32) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.11: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.c8b: init %i32 = splice_block %Int.as.Copy.impl.Op.call {
// CHECK:STDOUT:       %.f3d: %i32 = acquire_value %.5cf7ed.2
// CHECK:STDOUT:       %impl.elem0.5a8: %.2b9 = impl_witness_access %Copy.impl_witness.8af, element0 [concrete = %Int.as.Copy.impl.Op.cae]
// CHECK:STDOUT:       %bound_method.f74: <bound method> = bound_method %.f3d, %impl.elem0.5a8
// CHECK:STDOUT:       %specific_fn.61e: <specific function> = specific_function %impl.elem0.5a8, @Int.as.Copy.impl.Op(%int_32) [concrete = %Int.as.Copy.impl.Op.specific_fn]
// CHECK:STDOUT:       %bound_method.b76: <bound method> = bound_method %.f3d, %specific_fn.61e
// CHECK:STDOUT:       %Int.as.Copy.impl.Op.call: init %i32 = call %bound_method.b76(%.f3d)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple.24243e.3: %tuple.type.f7a = tuple_value (%inst.splice_block.426619.11) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.12: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %Box.cpp_destructor.type: type = fn_type @Box.cpp_destructor [concrete]
// CHECK:STDOUT:   %Box.cpp_destructor: %Box.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.fe1: <witness> = custom_witness (%Box.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.d4d: %SubobjectDestroy.type = facet_value %Box, (%custom_witness.fe1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.2f3: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.d4d) [concrete]
// CHECK:STDOUT:   %Destroy.facet.d8fda8.1: %Destroy.type = facet_value %Box, (%DestroyImpl.impl_witness.2f3, %custom_witness.fe1) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.13: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.532: init %empty_tuple.type = splice_block %SelfDestruct.call {
// CHECK:STDOUT:       %.3b4076.1: ref %Box = specific_inst @F.%b.var, @F(%i32)
// CHECK:STDOUT:       %Destroy.facet.d8fda8.2: %Destroy.type = facet_value %Box, (%DestroyImpl.impl_witness.2f3, %custom_witness.fe1) [concrete = %Destroy.facet.d8fda8.1]
// CHECK:STDOUT:       %.e82e70.1: %Destroy.type = converted %Box, %Destroy.facet.d8fda8.2 [concrete = %Destroy.facet.d8fda8.1]
// CHECK:STDOUT:       %Destroy.facet.d8fda8.3: %Destroy.type = facet_value %Box, (%DestroyImpl.impl_witness.2f3, %custom_witness.fe1) [concrete = %Destroy.facet.d8fda8.1]
// CHECK:STDOUT:       %.e82e70.2: %Destroy.type = converted %Box, %Destroy.facet.d8fda8.3 [concrete = %Destroy.facet.d8fda8.1]
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn.af845f.2(%.3b4076.1)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.14: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.3: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Box = %Box.template
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Box.template: %Box.type = struct_value () [concrete = constants.%Box.template]
// CHECK:STDOUT:   %Core.import_ref.654: %DefaultOrUnformed.assoc_type = import_ref Core//prelude/default, loc{{\d+_\d+}}, loaded [concrete = constants.%assoc0.fd1]
// CHECK:STDOUT:   %Box.decl: type = class_decl @Box [concrete = constants.%Box] {} {}
// CHECK:STDOUT:   %Core.import_ref.288: @T.as_type.as.DefaultOrUnformed.impl.9f9.%T.as_type.as.DefaultOrUnformed.impl.Op.type (%T.as_type.as.DefaultOrUnformed.impl.Op.type.4da) = import_ref Core//prelude/default, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DefaultOrUnformed.impl.9f9.%T.as_type.as.DefaultOrUnformed.impl.Op (constants.%T.as_type.as.DefaultOrUnformed.impl.Op.79f)]
// CHECK:STDOUT:   %DefaultOrUnformed.impl_witness_table.162 = impl_witness_table (%Core.import_ref.288), @T.as_type.as.DefaultOrUnformed.impl.9f9 [concrete]
// CHECK:STDOUT:   %Core.import_ref.c82: @DefaultOrUnformed.WithSelf.%DefaultOrUnformed.WithSelf.Op.type (%DefaultOrUnformed.WithSelf.Op.type.8ac) = import_ref Core//prelude/default, loc{{\d+_\d+}}, loaded [symbolic = @DefaultOrUnformed.WithSelf.%DefaultOrUnformed.WithSelf.Op (constants.%DefaultOrUnformed.WithSelf.Op.b27)]
// CHECK:STDOUT:   %Core.import_ref.3b9: @Int.as.AssignWith.impl.2d9.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.ff6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.2d9.%Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.4b3)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.802 = impl_witness_table (%Core.import_ref.3b9), @Int.as.AssignWith.impl.2d9 [concrete]
// CHECK:STDOUT:   %Core.import_ref.72f: @Int.as.Copy.impl.%Int.as.Copy.impl.Op.type (%Int.as.Copy.impl.Op.type.a1d) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.Copy.impl.%Int.as.Copy.impl.Op (constants.%Int.as.Copy.impl.Op.3c1)]
// CHECK:STDOUT:   %Copy.impl_witness_table.f44 = impl_witness_table (%Core.import_ref.72f), @Int.as.Copy.impl [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %T.patt.loc7_7.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc7_7.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:     %v.param_patt.loc7_16.1: @F.%pattern_type.loc7 (%pattern_type.51d1c4.1) = value_param_pattern [symbolic = %v.param_patt.loc7_16.2 (constants.%v.param_patt.4a6)]
// CHECK:STDOUT:     %v.patt.loc7_16.1: @F.%pattern_type.loc7 (%pattern_type.51d1c4.1) = wrapper_binding_pattern v, %v.param_patt.loc7_16.1 [symbolic = %v.patt.loc7_16.2 (constants.%v.patt.0d3)]
// CHECK:STDOUT:     %return.param_patt.loc7_24.1: @F.%pattern_type.loc7 (%pattern_type.51d1c4.1) = out_param_pattern [symbolic = %return.param_patt.loc7_24.2 (constants.%return.param_patt.41d2d9.1)]
// CHECK:STDOUT:     %return.patt.loc7_21.1: @F.%pattern_type.loc7 (%pattern_type.51d1c4.1) = return_slot_pattern %return.param_patt.loc7_24.1, %T.ref.loc7_24 [symbolic = %return.patt.loc7_21.2 (constants.%return.patt.b39)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %T.ref.loc7_24: type = name_ref T, %T.loc7_7.2 [symbolic = %T.loc7_7.1 (constants.%T.67d)]
// CHECK:STDOUT:     %.loc7_24.2: Core.Form = init_form %T.ref.loc7_24 [symbolic = %.loc7_24.1 (constants.%.184347.1)]
// CHECK:STDOUT:     %.loc7_9.1: type = splice_block %.loc7_9.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc7_9.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc7_7.2: type = symbolic_binding T, 0 [symbolic = %T.loc7_7.1 (constants.%T.67d)]
// CHECK:STDOUT:     %v.param: @F.%T.loc7_7.1 (%T.67d) = value_param call_param0
// CHECK:STDOUT:     %T.ref.loc7_18: type = name_ref T, %T.loc7_7.2 [symbolic = %T.loc7_7.1 (constants.%T.67d)]
// CHECK:STDOUT:     %v: @F.%T.loc7_7.1 (%T.67d) = wrapper_binding v, %v.param
// CHECK:STDOUT:     %return.param: ref @F.%T.loc7_7.1 (%T.67d) = out_param call_param1
// CHECK:STDOUT:     %return: ref @F.%T.loc7_7.1 (%T.67d) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc7_7.2: type) {
// CHECK:STDOUT:   %T.patt.loc7_7.2: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc7_7.2 (constants.%T.patt.3a0592.1)]
// CHECK:STDOUT:   %T.loc7_7.1: type = symbolic_binding T, 0 [symbolic = %T.loc7_7.1 (constants.%T.67d)]
// CHECK:STDOUT:   %pattern_type.loc7: type = pattern_type %T.loc7_7.1 [symbolic = %pattern_type.loc7 (constants.%pattern_type.51d1c4.1)]
// CHECK:STDOUT:   %v.param_patt.loc7_16.2: @F.%pattern_type.loc7 (%pattern_type.51d1c4.1) = value_param_pattern [symbolic = %v.param_patt.loc7_16.2 (constants.%v.param_patt.4a6)]
// CHECK:STDOUT:   %v.patt.loc7_16.2: @F.%pattern_type.loc7 (%pattern_type.51d1c4.1) = wrapper_binding_pattern v, %v.param_patt.loc7_16.2 [symbolic = %v.patt.loc7_16.2 (constants.%v.patt.0d3)]
// CHECK:STDOUT:   %.loc7_24.1: Core.Form = init_form %T.loc7_7.1 [symbolic = %.loc7_24.1 (constants.%.184347.1)]
// CHECK:STDOUT:   %return.param_patt.loc7_24.2: @F.%pattern_type.loc7 (%pattern_type.51d1c4.1) = out_param_pattern [symbolic = %return.param_patt.loc7_24.2 (constants.%return.param_patt.41d2d9.1)]
// CHECK:STDOUT:   %return.patt.loc7_21.2: @F.%pattern_type.loc7 (%pattern_type.51d1c4.1) = return_slot_pattern %return.param_patt.loc7_24.2, %T.loc7_7.1 [symbolic = %return.patt.loc7_21.2 (constants.%return.patt.b39)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc7: <witness> = require_complete_type %T.loc7_7.1 [symbolic = %require_complete.loc7 (constants.%require_complete.9443dd.1)]
// CHECK:STDOUT:   %.loc8_18.2: type = template_inst %T.loc7_7.1 [template = %.loc8_18.2 (constants.%.a92)]
// CHECK:STDOUT:   %.loc8_19.6: <instruction> = call_action (%Box.ref, %.loc8_18.1), false [template]
// CHECK:STDOUT:   %.loc8_19.7: type = type_of_inst %.loc8_19.6 [template = %.loc8_19.7 (constants.%.218)]
// CHECK:STDOUT:   %.loc8_19.8: @F.%.loc8_19.7 (%.218) = splice_inst %.loc8_19.6 [template = %.loc8_19.8 (constants.%.55c)]
// CHECK:STDOUT:   %.loc8_19.9: <instruction> = convert_to_value_action %.loc8_19.4, type [template]
// CHECK:STDOUT:   %.loc8_19.10: type = splice_inst %.loc8_19.9 [template = %.loc8_19.10 (constants.%.537)]
// CHECK:STDOUT:   %require_complete.loc8: <witness> = require_complete_type %.loc8_19.10 [template = %require_complete.loc8 (constants.%require_complete.cb0)]
// CHECK:STDOUT:   %pattern_type.loc8: type = pattern_type %.loc8_19.10 [template = %pattern_type.loc8 (constants.%pattern_type.fcb8)]
// CHECK:STDOUT:   %b.patt.loc8_8.2: @F.%pattern_type.loc8 (%pattern_type.fcb8) = ref_binding_pattern b [template = %b.patt.loc8_8.2 (constants.%b.patt.ef6)]
// CHECK:STDOUT:   %b.var_patt.loc8_3.2: @F.%pattern_type.loc8 (%pattern_type.fcb8) = var_pattern %b.patt.loc8_8.2 [template = %b.var_patt.loc8_3.2 (constants.%b.var_patt.20b)]
// CHECK:STDOUT:   %DefaultOrUnformed.lookup_impl_witness: <witness> = lookup_impl_witness %.loc8_19.10, @DefaultOrUnformed [template = %DefaultOrUnformed.lookup_impl_witness (constants.%DefaultOrUnformed.lookup_impl_witness)]
// CHECK:STDOUT:   %DefaultOrUnformed.facet.loc8_20.2: %DefaultOrUnformed.type = facet_value %.loc8_19.10, (%DefaultOrUnformed.lookup_impl_witness) [template = %DefaultOrUnformed.facet.loc8_20.2 (constants.%DefaultOrUnformed.facet.67e)]
// CHECK:STDOUT:   %.loc8_20.6: <instruction> = access_member_action %.loc8_20.1, Op [template]
// CHECK:STDOUT:   %.loc8_20.7: type = type_of_inst %.loc8_20.6 [template = %.loc8_20.7 (constants.%.77d)]
// CHECK:STDOUT:   %.loc8_20.8: @F.%.loc8_20.7 (%.77d) = splice_inst %.loc8_20.6 [template = %.loc8_20.8 (constants.%.984)]
// CHECK:STDOUT:   %.loc8_20.9: <instruction> = call_action (%.loc8_20.3), false [template]
// CHECK:STDOUT:   %.loc8_20.10: type = type_of_inst %.loc8_20.9 [template = %.loc8_20.10 (constants.%.b48)]
// CHECK:STDOUT:   %.loc8_20.11: @F.%.loc8_20.10 (%.b48) = splice_inst %.loc8_20.9 [template = %.loc8_20.11 (constants.%.e18)]
// CHECK:STDOUT:   %.loc8_3.4: %tuple.type.f7a = initialize_action %.loc8_20.5, %.loc8_19.10, %b.var, none, false [template]
// CHECK:STDOUT:   %tuple.elem0.loc8: <instruction> = tuple_access %.loc8_3.4, element0 [template]
// CHECK:STDOUT:   %.loc8_3.5: @F.%.loc8_19.10 (%.537) = splice_inst %tuple.elem0.loc8 [template = %.loc8_3.5 (constants.%.5d6)]
// CHECK:STDOUT:   %.loc9_4.3: <instruction> = access_member_action %b.ref.loc9, value [template]
// CHECK:STDOUT:   %.loc9_4.4: type = type_of_inst %.loc9_4.3 [template = %.loc9_4.4 (constants.%.b276ea.1)]
// CHECK:STDOUT:   %.loc9_4.5: @F.%.loc9_4.4 (%.b276ea.1) = splice_inst %.loc9_4.3 [template = %.loc9_4.5 (constants.%.06fc86.1)]
// CHECK:STDOUT:   %.loc9_11.5: %tuple.type.f7a = assign_action %.loc9_4.2, %v.ref [template]
// CHECK:STDOUT:   %tuple.elem0.loc9: <instruction> = tuple_access %.loc9_11.5, element0 [template]
// CHECK:STDOUT:   %.loc9_11.6: type = type_of_inst %tuple.elem0.loc9 [template = %.loc9_11.6 (constants.%.1db)]
// CHECK:STDOUT:   %.loc9_11.7: @F.%.loc9_11.6 (%.1db) = splice_inst %tuple.elem0.loc9 [template = %.loc9_11.7 (constants.%.f42)]
// CHECK:STDOUT:   %require_complete.loc9: <witness> = require_complete_type %.loc9_11.6 [template = %require_complete.loc9 (constants.%require_complete.2fe)]
// CHECK:STDOUT:   %.loc9_11.8: <instruction> = convert_to_category_action %.loc9_11.2, element9 [template]
// CHECK:STDOUT:   %.loc9_11.9: @F.%.loc9_11.6 (%.1db) = splice_inst %.loc9_11.8 [template = %.loc9_11.9 (constants.%.9b7)]
// CHECK:STDOUT:   %.loc9_11.10: <instruction> = destroy_temporaries_action (%.loc9_11.8, %.loc9_4.3), invalid [template]
// CHECK:STDOUT:   %.loc9_11.11: %empty_tuple.type = splice_inst %.loc9_11.10 [template = %.loc9_11.11 (constants.%.4d6)]
// CHECK:STDOUT:   %.loc10_11.3: <instruction> = access_member_action %b.ref.loc10, value [template]
// CHECK:STDOUT:   %.loc10_11.4: type = type_of_inst %.loc10_11.3 [template = %.loc10_11.4 (constants.%.b276ea.2)]
// CHECK:STDOUT:   %.loc10_11.5: @F.%.loc10_11.4 (%.b276ea.2) = splice_inst %.loc10_11.3 [template = %.loc10_11.5 (constants.%.06fc86.2)]
// CHECK:STDOUT:   %.loc10_17.3: %tuple.type.f7a = initialize_action %.loc10_11.2, %T.loc7_7.1, %return.param, none, false [template]
// CHECK:STDOUT:   %tuple.elem0.loc10: <instruction> = tuple_access %.loc10_17.3, element0 [template]
// CHECK:STDOUT:   %.loc10_17.4: @F.%T.loc7_7.1 (%T.67d) = splice_inst %tuple.elem0.loc10 [template = %.loc10_17.4 (constants.%.38e)]
// CHECK:STDOUT:   %.loc10_17.5: <instruction> = destroy_temporaries_action (%.loc10_17.3, %.loc10_11.3, %.loc8_3.4, %.loc8_20.9, %.loc8_20.6), invalid [template]
// CHECK:STDOUT:   %.loc10_17.6: %empty_tuple.type = splice_inst %.loc10_17.5 [template = %.loc10_17.6 (constants.%.eb9)]
// CHECK:STDOUT:   %.loc8_3.6: <instruction> = call_action (constants.%SelfDestruct, %b.var), true [template]
// CHECK:STDOUT:   %.loc8_3.7: type = type_of_inst %.loc8_3.6 [template = %.loc8_3.7 (constants.%.9da)]
// CHECK:STDOUT:   %.loc8_3.8: @F.%.loc8_3.7 (%.9da) = splice_inst %.loc8_3.6 [template = %.loc8_3.8 (constants.%.4be)]
// CHECK:STDOUT:   %.loc8_19.11: <instruction> = destroy_temporaries_action (%.loc8_19.6), invalid [template]
// CHECK:STDOUT:   %.loc8_19.12: %empty_tuple.type = splice_inst %.loc8_19.11 [template = %.loc8_19.12 (constants.%.a8b)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%v.param: @F.%T.loc7_7.1 (%T.67d)) -> out %return.param: @F.%T.loc7_7.1 (%T.67d) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %b.var: ref @F.%.loc8_19.10 (%.537) = var_storage %b.var_patt.loc8_3.1
// CHECK:STDOUT:     %DefaultOrUnformed.facet.loc8_20.1: %DefaultOrUnformed.type = facet_value constants.%.537, (constants.%DefaultOrUnformed.lookup_impl_witness) [template = %DefaultOrUnformed.facet.loc8_20.2 (constants.%DefaultOrUnformed.facet.67e)]
// CHECK:STDOUT:     %.loc8_20.1: %DefaultOrUnformed.type = converted constants.%.537, %DefaultOrUnformed.facet.loc8_20.1 [template = %DefaultOrUnformed.facet.loc8_20.2 (constants.%DefaultOrUnformed.facet.67e)]
// CHECK:STDOUT:     %.loc8_20.2: type = type_of_inst %.loc8_20.6 [template = %.loc8_20.7 (constants.%.77d)]
// CHECK:STDOUT:     %.loc8_20.3: @F.%.loc8_20.7 (%.77d) = splice_inst %.loc8_20.6 [template = %.loc8_20.8 (constants.%.984)]
// CHECK:STDOUT:     %.loc8_20.4: type = type_of_inst %.loc8_20.9 [template = %.loc8_20.10 (constants.%.b48)]
// CHECK:STDOUT:     %.loc8_20.5: @F.%.loc8_20.10 (%.b48) = splice_inst %.loc8_20.9 [template = %.loc8_20.11 (constants.%.e18)]
// CHECK:STDOUT:     %.loc8_3.1: @F.%.loc8_19.10 (%.537) = splice_inst %tuple.elem0.loc8 [template = %.loc8_3.5 (constants.%.5d6)]
// CHECK:STDOUT:     assign %b.var, %.loc8_3.1
// CHECK:STDOUT:     %.loc8_19.1: type = splice_block %.loc8_19.5 [template = %.loc8_19.10 (constants.%.537)] {
// CHECK:STDOUT:       %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:       %Box.ref: %Box.type = name_ref Box, imports.%Box.template [concrete = constants.%Box.template]
// CHECK:STDOUT:       %T.ref.loc8: type = name_ref T, %T.loc7_7.2 [symbolic = %T.loc7_7.1 (constants.%T.67d)]
// CHECK:STDOUT:       %.loc8_18.1: type = template_inst %T.ref.loc8 [template = %.loc8_18.2 (constants.%.a92)]
// CHECK:STDOUT:       %.loc8_19.3: type = type_of_inst %.loc8_19.6 [template = %.loc8_19.7 (constants.%.218)]
// CHECK:STDOUT:       %.loc8_19.4: @F.%.loc8_19.7 (%.218) = splice_inst %.loc8_19.6 [template = %.loc8_19.8 (constants.%.55c)]
// CHECK:STDOUT:       %.loc8_19.5: type = splice_inst %.loc8_19.9 [template = %.loc8_19.10 (constants.%.537)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b: ref @F.%.loc8_19.10 (%.537) = wrapper_binding b, %b.var
// CHECK:STDOUT:     name_binding_decl {
// CHECK:STDOUT:       %b.patt.loc8_8.1: @F.%pattern_type.loc8 (%pattern_type.fcb8) = ref_binding_pattern b [template = %b.patt.loc8_8.2 (constants.%b.patt.ef6)]
// CHECK:STDOUT:       %b.var_patt.loc8_3.1: @F.%pattern_type.loc8 (%pattern_type.fcb8) = var_pattern %b.patt.loc8_8.1 [template = %b.var_patt.loc8_3.2 (constants.%b.var_patt.20b)]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %b.ref.loc9: ref @F.%.loc8_19.10 (%.537) = name_ref b, %b
// CHECK:STDOUT:     %.loc9_4.1: type = type_of_inst %.loc9_4.3 [template = %.loc9_4.4 (constants.%.b276ea.1)]
// CHECK:STDOUT:     %.loc9_4.2: @F.%.loc9_4.4 (%.b276ea.1) = splice_inst %.loc9_4.3 [template = %.loc9_4.5 (constants.%.06fc86.1)]
// CHECK:STDOUT:     %v.ref: @F.%T.loc7_7.1 (%T.67d) = name_ref v, %v
// CHECK:STDOUT:     %.loc9_11.1: type = type_of_inst %tuple.elem0.loc9 [template = %.loc9_11.6 (constants.%.1db)]
// CHECK:STDOUT:     %.loc9_11.2: @F.%.loc9_11.6 (%.1db) = splice_inst %tuple.elem0.loc9 [template = %.loc9_11.7 (constants.%.f42)]
// CHECK:STDOUT:     %.loc9_11.3: @F.%.loc9_11.6 (%.1db) = splice_inst %.loc9_11.8 [template = %.loc9_11.9 (constants.%.9b7)]
// CHECK:STDOUT:     %.loc9_11.4: %empty_tuple.type = splice_inst %.loc9_11.10 [template = %.loc9_11.11 (constants.%.4d6)]
// CHECK:STDOUT:     %b.ref.loc10: ref @F.%.loc8_19.10 (%.537) = name_ref b, %b
// CHECK:STDOUT:     %.loc10_11.1: type = type_of_inst %.loc10_11.3 [template = %.loc10_11.4 (constants.%.b276ea.2)]
// CHECK:STDOUT:     %.loc10_11.2: @F.%.loc10_11.4 (%.b276ea.2) = splice_inst %.loc10_11.3 [template = %.loc10_11.5 (constants.%.06fc86.2)]
// CHECK:STDOUT:     %.loc10_17.1: @F.%T.loc7_7.1 (%T.67d) = splice_inst %tuple.elem0.loc10 [template = %.loc10_17.4 (constants.%.38e)]
// CHECK:STDOUT:     %.loc10_17.2: %empty_tuple.type = splice_inst %.loc10_17.5 [template = %.loc10_17.6 (constants.%.eb9)]
// CHECK:STDOUT:     %.loc8_3.2: type = type_of_inst %.loc8_3.6 [template = %.loc8_3.7 (constants.%.9da)]
// CHECK:STDOUT:     %.loc8_3.3: @F.%.loc8_3.7 (%.9da) = splice_inst %.loc8_3.6 [template = %.loc8_3.8 (constants.%.4be)]
// CHECK:STDOUT:     %.loc8_19.2: %empty_tuple.type = splice_inst %.loc8_19.11 [template = %.loc8_19.12 (constants.%.a8b)]
// CHECK:STDOUT:     return %.loc10_17.1 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.67d) {
// CHECK:STDOUT:   %T.patt.loc7_7.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc7_7.1 => constants.%T.67d
// CHECK:STDOUT:   %pattern_type.loc7 => constants.%pattern_type.51d1c4.1
// CHECK:STDOUT:   %v.param_patt.loc7_16.2 => constants.%v.param_patt.4a6
// CHECK:STDOUT:   %v.patt.loc7_16.2 => constants.%v.patt.0d3
// CHECK:STDOUT:   %.loc7_24.1 => constants.%.184347.1
// CHECK:STDOUT:   %return.param_patt.loc7_24.2 => constants.%return.param_patt.41d2d9.1
// CHECK:STDOUT:   %return.patt.loc7_21.2 => constants.%return.patt.b39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc7_7.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc7_7.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type.loc7 => constants.%pattern_type.d94
// CHECK:STDOUT:   %v.param_patt.loc7_16.2 => constants.%v.param_patt.9d4
// CHECK:STDOUT:   %v.patt.loc7_16.2 => constants.%v.patt.58a
// CHECK:STDOUT:   %.loc7_24.1 => constants.%.0b3
// CHECK:STDOUT:   %return.param_patt.loc7_24.2 => constants.%return.param_patt.299
// CHECK:STDOUT:   %return.patt.loc7_21.2 => constants.%return.patt.6fa
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc7 => constants.%complete_type.f8a
// CHECK:STDOUT:   %.loc8_18.2 => constants.%i32
// CHECK:STDOUT:   %.loc8_19.6 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc8_19.7 => type
// CHECK:STDOUT:   %.loc8_19.8 => constants.%Box
// CHECK:STDOUT:   %.loc8_19.9 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc8_19.10 => constants.%Box
// CHECK:STDOUT:   %require_complete.loc8 => constants.%complete_type.5f5
// CHECK:STDOUT:   %pattern_type.loc8 => constants.%pattern_type.070
// CHECK:STDOUT:   %b.patt.loc8_8.2 => constants.%b.patt.257
// CHECK:STDOUT:   %b.var_patt.loc8_3.2 => constants.%b.var_patt.12d
// CHECK:STDOUT:   %DefaultOrUnformed.lookup_impl_witness => constants.%DefaultOrUnformed.impl_witness.993
// CHECK:STDOUT:   %DefaultOrUnformed.facet.loc8_20.2 => constants.%DefaultOrUnformed.facet.166
// CHECK:STDOUT:   %.loc8_20.6 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc8_20.7 => constants.%.cad
// CHECK:STDOUT:   %.loc8_20.8 => constants.%T.as_type.as.DefaultOrUnformed.impl.Op.8db
// CHECK:STDOUT:   %.loc8_20.9 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc8_20.10 => constants.%Box
// CHECK:STDOUT:   %.loc8_20.11 => <not constant>
// CHECK:STDOUT:   %.loc8_3.4 => constants.%tuple.24243e.1
// CHECK:STDOUT:   %tuple.elem0.loc8 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc8_3.5 => <not constant>
// CHECK:STDOUT:   %.loc9_4.3 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %.loc9_4.4 => constants.%i32
// CHECK:STDOUT:   %.loc9_4.5 => <not constant>
// CHECK:STDOUT:   %.loc9_11.5 => constants.%tuple.24243e.2
// CHECK:STDOUT:   %tuple.elem0.loc9 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc9_11.6 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc9_11.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc9 => constants.%complete_type.782
// CHECK:STDOUT:   %.loc9_11.8 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc9_11.9 => <not constant>
// CHECK:STDOUT:   %.loc9_11.10 => constants.%inst.splice_block.426619.9
// CHECK:STDOUT:   %.loc9_11.11 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc10_11.3 => constants.%inst.splice_block.426619.10
// CHECK:STDOUT:   %.loc10_11.4 => constants.%i32
// CHECK:STDOUT:   %.loc10_11.5 => <not constant>
// CHECK:STDOUT:   %.loc10_17.3 => constants.%tuple.24243e.3
// CHECK:STDOUT:   %tuple.elem0.loc10 => constants.%inst.splice_block.426619.11
// CHECK:STDOUT:   %.loc10_17.4 => <not constant>
// CHECK:STDOUT:   %.loc10_17.5 => constants.%inst.splice_block.426619.12
// CHECK:STDOUT:   %.loc10_17.6 => constants.%empty_tuple
// CHECK:STDOUT:   %.loc8_3.6 => constants.%inst.splice_block.426619.13
// CHECK:STDOUT:   %.loc8_3.7 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc8_3.8 => <not constant>
// CHECK:STDOUT:   %.loc8_19.11 => constants.%inst.splice_block.426619.14
// CHECK:STDOUT:   %.loc8_19.12 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- function_template_call.carbon = $function_template_call
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %.Self.frozen: type = symbolic_binding .Self [symbolic_self]
// CHECK:STDOUT:   %pattern_type.9a5: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0: %pattern_type.9a5 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %pattern_type.51d1c4.1: type = pattern_type %T.67d [symbolic]
// CHECK:STDOUT:   %v.param_patt.4a6: %pattern_type.51d1c4.1 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %v.patt.0d3: %pattern_type.51d1c4.1 = wrapper_binding_pattern v, %v.param_patt.4a6 [symbolic]
// CHECK:STDOUT:   %.184347.1: Core.Form = init_form %T.67d [symbolic]
// CHECK:STDOUT:   %return.param_patt.41d2d9.1: %pattern_type.51d1c4.1 = out_param_pattern [symbolic]
// CHECK:STDOUT:   %return.patt.b39: %pattern_type.51d1c4.1 = return_slot_pattern %return.param_patt.41d2d9.1, %T.67d [symbolic]
// CHECK:STDOUT:   %F.type: type = fn_type @F [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %F: %F.type = struct_value () [concrete]
// CHECK:STDOUT:   %require_complete.9443dd.1: <witness> = require_complete_type %T.67d [symbolic]
// CHECK:STDOUT:   %Twice.cpp_overload_set.type: type = cpp_overload_set_type @Twice.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Twice.cpp_overload_set.value: %Twice.cpp_overload_set.type = cpp_overload_set_value @Twice.cpp_overload_set [concrete]
// CHECK:STDOUT:   %.e16: type = type_of_inst @F.%.loc8_21.3 [template]
// CHECK:STDOUT:   %.275: %.e16 = splice_inst @F.%.loc8_21.3 [template]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (<instruction>) [concrete]
// CHECK:STDOUT:   %.38e: %T.67d = splice_inst @F.%tuple.elem0 [template]
// CHECK:STDOUT:   %.10c: %empty_tuple.type = splice_inst @F.%.loc8_22.5 [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32 [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %v.param_patt.9d4: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %v.patt.58a: %pattern_type.d94 = wrapper_binding_pattern v, %v.param_patt.9d4 [concrete]
// CHECK:STDOUT:   %Twice__carbon_thunk.type: type = fn_type @Twice__carbon_thunk [concrete]
// CHECK:STDOUT:   %Twice__carbon_thunk: %Twice__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.3ae: init %i32 = splice_block %Twice__carbon_thunk.call {
// CHECK:STDOUT:       %.88f: %i32 = specific_inst @F.%v.ref, @F(%i32)
// CHECK:STDOUT:       %Twice__carbon_thunk.call: init %i32 = call imports.%Twice__carbon_thunk.decl(%.88f)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.214: init %i32 = splice_block %.3ae {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple: %tuple.type = tuple_value (%inst.splice_block.426619.2) [concrete]
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .Twice = %Twice.cpp_overload_set.value
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Twice.cpp_overload_set.value: %Twice.cpp_overload_set.type = cpp_overload_set_value @Twice.cpp_overload_set [concrete = constants.%Twice.cpp_overload_set.value]
// CHECK:STDOUT:   %Twice__carbon_thunk.decl: %Twice__carbon_thunk.type = fn_decl @Twice__carbon_thunk [concrete = constants.%Twice__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %F.decl: %F.type = fn_decl @F [concrete = constants.%F] {
// CHECK:STDOUT:     %T.patt.loc7_7.1: %pattern_type.9a5 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc7_7.2 (constants.%T.patt.3a0)]
// CHECK:STDOUT:     %v.param_patt.loc7_16.1: @F.%pattern_type (%pattern_type.51d1c4.1) = value_param_pattern [symbolic = %v.param_patt.loc7_16.2 (constants.%v.param_patt.4a6)]
// CHECK:STDOUT:     %v.patt.loc7_16.1: @F.%pattern_type (%pattern_type.51d1c4.1) = wrapper_binding_pattern v, %v.param_patt.loc7_16.1 [symbolic = %v.patt.loc7_16.2 (constants.%v.patt.0d3)]
// CHECK:STDOUT:     %return.param_patt.loc7_24.1: @F.%pattern_type (%pattern_type.51d1c4.1) = out_param_pattern [symbolic = %return.param_patt.loc7_24.2 (constants.%return.param_patt.41d2d9.1)]
// CHECK:STDOUT:     %return.patt.loc7_21.1: @F.%pattern_type (%pattern_type.51d1c4.1) = return_slot_pattern %return.param_patt.loc7_24.1, %T.ref.loc7_24 [symbolic = %return.patt.loc7_21.2 (constants.%return.patt.b39)]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %T.ref.loc7_24: type = name_ref T, %T.loc7_7.2 [symbolic = %T.loc7_7.1 (constants.%T.67d)]
// CHECK:STDOUT:     %.loc7_24.2: Core.Form = init_form %T.ref.loc7_24 [symbolic = %.loc7_24.1 (constants.%.184347.1)]
// CHECK:STDOUT:     %.loc7_9.1: type = splice_block %.loc7_9.2 [concrete = type] {
// CHECK:STDOUT:       %.Self.frozen: type = symbolic_binding .Self [symbolic_self = constants.%.Self.frozen]
// CHECK:STDOUT:       %.loc7_9.2: type = type_literal type [concrete = type]
// CHECK:STDOUT:     }
// CHECK:STDOUT:     %T.loc7_7.2: type = symbolic_binding T, 0 [symbolic = %T.loc7_7.1 (constants.%T.67d)]
// CHECK:STDOUT:     %v.param: @F.%T.loc7_7.1 (%T.67d) = value_param call_param0
// CHECK:STDOUT:     %T.ref.loc7_18: type = name_ref T, %T.loc7_7.2 [symbolic = %T.loc7_7.1 (constants.%T.67d)]
// CHECK:STDOUT:     %v: @F.%T.loc7_7.1 (%T.67d) = wrapper_binding v, %v.param
// CHECK:STDOUT:     %return.param: ref @F.%T.loc7_7.1 (%T.67d) = out_param call_param1
// CHECK:STDOUT:     %return: ref @F.%T.loc7_7.1 (%T.67d) = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc7_7.2: type) {
// CHECK:STDOUT:   %T.patt.loc7_7.2: %pattern_type.9a5 = symbolic_binding_pattern T, 0 [symbolic = %T.patt.loc7_7.2 (constants.%T.patt.3a0)]
// CHECK:STDOUT:   %T.loc7_7.1: type = symbolic_binding T, 0 [symbolic = %T.loc7_7.1 (constants.%T.67d)]
// CHECK:STDOUT:   %pattern_type: type = pattern_type %T.loc7_7.1 [symbolic = %pattern_type (constants.%pattern_type.51d1c4.1)]
// CHECK:STDOUT:   %v.param_patt.loc7_16.2: @F.%pattern_type (%pattern_type.51d1c4.1) = value_param_pattern [symbolic = %v.param_patt.loc7_16.2 (constants.%v.param_patt.4a6)]
// CHECK:STDOUT:   %v.patt.loc7_16.2: @F.%pattern_type (%pattern_type.51d1c4.1) = wrapper_binding_pattern v, %v.param_patt.loc7_16.2 [symbolic = %v.patt.loc7_16.2 (constants.%v.patt.0d3)]
// CHECK:STDOUT:   %.loc7_24.1: Core.Form = init_form %T.loc7_7.1 [symbolic = %.loc7_24.1 (constants.%.184347.1)]
// CHECK:STDOUT:   %return.param_patt.loc7_24.2: @F.%pattern_type (%pattern_type.51d1c4.1) = out_param_pattern [symbolic = %return.param_patt.loc7_24.2 (constants.%return.param_patt.41d2d9.1)]
// CHECK:STDOUT:   %return.patt.loc7_21.2: @F.%pattern_type (%pattern_type.51d1c4.1) = return_slot_pattern %return.param_patt.loc7_24.2, %T.loc7_7.1 [symbolic = %return.patt.loc7_21.2 (constants.%return.patt.b39)]
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete: <witness> = require_complete_type %T.loc7_7.1 [symbolic = %require_complete (constants.%require_complete.9443dd.1)]
// CHECK:STDOUT:   %.loc8_21.3: <instruction> = call_action (%Twice.ref, %v.ref), false [template]
// CHECK:STDOUT:   %.loc8_21.4: type = type_of_inst %.loc8_21.3 [template = %.loc8_21.4 (constants.%.e16)]
// CHECK:STDOUT:   %.loc8_21.5: @F.%.loc8_21.4 (%.e16) = splice_inst %.loc8_21.3 [template = %.loc8_21.5 (constants.%.275)]
// CHECK:STDOUT:   %.loc8_22.3: %tuple.type = initialize_action %.loc8_21.2, %T.loc7_7.1, %return.param, none, false [template]
// CHECK:STDOUT:   %tuple.elem0: <instruction> = tuple_access %.loc8_22.3, element0 [template]
// CHECK:STDOUT:   %.loc8_22.4: @F.%T.loc7_7.1 (%T.67d) = splice_inst %tuple.elem0 [template = %.loc8_22.4 (constants.%.38e)]
// CHECK:STDOUT:   %.loc8_22.5: <instruction> = destroy_temporaries_action (%.loc8_22.3, %.loc8_21.3), invalid [template]
// CHECK:STDOUT:   %.loc8_22.6: %empty_tuple.type = splice_inst %.loc8_22.5 [template = %.loc8_22.6 (constants.%.10c)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%v.param: @F.%T.loc7_7.1 (%T.67d)) -> out %return.param: @F.%T.loc7_7.1 (%T.67d) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %Twice.ref: %Twice.cpp_overload_set.type = name_ref Twice, imports.%Twice.cpp_overload_set.value [concrete = constants.%Twice.cpp_overload_set.value]
// CHECK:STDOUT:     %v.ref: @F.%T.loc7_7.1 (%T.67d) = name_ref v, %v
// CHECK:STDOUT:     %.loc8_21.1: type = type_of_inst %.loc8_21.3 [template = %.loc8_21.4 (constants.%.e16)]
// CHECK:STDOUT:     %.loc8_21.2: @F.%.loc8_21.4 (%.e16) = splice_inst %.loc8_21.3 [template = %.loc8_21.5 (constants.%.275)]
// CHECK:STDOUT:     %.loc8_22.1: @F.%T.loc7_7.1 (%T.67d) = splice_inst %tuple.elem0 [template = %.loc8_22.4 (constants.%.38e)]
// CHECK:STDOUT:     %.loc8_22.2: %empty_tuple.type = splice_inst %.loc8_22.5 [template = %.loc8_22.6 (constants.%.10c)]
// CHECK:STDOUT:     return %.loc8_22.1 to %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.67d) {
// CHECK:STDOUT:   %T.patt.loc7_7.2 => constants.%T.patt.3a0
// CHECK:STDOUT:   %T.loc7_7.1 => constants.%T.67d
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d1c4.1
// CHECK:STDOUT:   %v.param_patt.loc7_16.2 => constants.%v.param_patt.4a6
// CHECK:STDOUT:   %v.patt.loc7_16.2 => constants.%v.patt.0d3
// CHECK:STDOUT:   %.loc7_24.1 => constants.%.184347.1
// CHECK:STDOUT:   %return.param_patt.loc7_24.2 => constants.%return.param_patt.41d2d9.1
// CHECK:STDOUT:   %return.patt.loc7_21.2 => constants.%return.patt.b39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%i32) {
// CHECK:STDOUT:   %T.patt.loc7_7.2 => constants.%T.patt.3a0
// CHECK:STDOUT:   %T.loc7_7.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %v.param_patt.loc7_16.2 => constants.%v.param_patt.9d4
// CHECK:STDOUT:   %v.patt.loc7_16.2 => constants.%v.patt.58a
// CHECK:STDOUT:   %.loc7_24.1 => constants.%.0b3
// CHECK:STDOUT:   %return.param_patt.loc7_24.2 => constants.%return.param_patt.299
// CHECK:STDOUT:   %return.patt.loc7_21.2 => constants.%return.patt.6fa
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type.f8a
// CHECK:STDOUT:   %.loc8_21.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc8_21.4 => constants.%i32
// CHECK:STDOUT:   %.loc8_21.5 => <not constant>
// CHECK:STDOUT:   %.loc8_22.3 => constants.%tuple
// CHECK:STDOUT:   %tuple.elem0 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc8_22.4 => <not constant>
// CHECK:STDOUT:   %.loc8_22.5 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc8_22.6 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- alias_of_constant_through_specific.carbon = $alias_of_constant_through_specific
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Checked.type: type = parameterized_class_name_type @Checked [concrete]
// CHECK:STDOUT:   %Checked.generic: %Checked.type = struct_value () [concrete]
// CHECK:STDOUT:   %Template.type: type = parameterized_class_name_type @Template [concrete]
// CHECK:STDOUT:   %Template.generic: %Template.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_32.be027e.1: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32.72395b.1: type = class_type @Int, @Int(%int_32.be027e.1) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32.72395b.1 [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32.72395b.1 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32.72395b.1 [concrete]
// CHECK:STDOUT:   %Take.type: type = fn_type @Take [concrete]
// CHECK:STDOUT:   %Take: %Take.type = struct_value () [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %a.patt: %pattern_type.d94 = value_binding_pattern a [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %f64: type = class_type @Float, @Float(%int_64) [concrete]
// CHECK:STDOUT:   %Checked.aa4: type = class_type @Checked, @Checked(%f64) [concrete]
// CHECK:STDOUT:   %const.003: type = const_type %i32.72395b.1 [concrete]
// CHECK:STDOUT:   %pattern_type.a76: type = pattern_type %const.003 [concrete]
// CHECK:STDOUT:   %size.patt.223573.1: %pattern_type.a76 = ref_binding_pattern size [concrete]
// CHECK:STDOUT:   %size.var_patt.a9534f.1: %pattern_type.a76 = var_pattern %size.patt.223573.1 [concrete]
// CHECK:STDOUT:   %size.var.bf384b.1: ref %i32.72395b.1 = var_storage imports.%size.var_patt.a9534f.1 [concrete]
// CHECK:STDOUT:   %int_8: %i32.72395b.1 = int_value 8 [concrete]
// CHECK:STDOUT:   %int_16: Core.IntLiteral = int_value 16 [concrete]
// CHECK:STDOUT:   %i16: type = class_type @Int, @Int(%int_16) [concrete]
// CHECK:STDOUT:   %Template.452: type = class_type @Template, @Template(%i16) [concrete]
// CHECK:STDOUT:   %size.patt.223573.2: %pattern_type.a76 = ref_binding_pattern size [concrete]
// CHECK:STDOUT:   %size.var_patt.a9534f.2: %pattern_type.a76 = var_pattern %size.patt.223573.2 [concrete]
// CHECK:STDOUT:   %size.var.bf384b.2: ref %i32.72395b.1 = var_storage imports.%size.var_patt.a9534f.2 [concrete]
// CHECK:STDOUT:   %int_2: %i32.72395b.1 = int_value 2 [concrete]
// CHECK:STDOUT:   %AddWith.type.ff2: type = facet_type <@AddWith, @AddWith(%i32.72395b.1)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.543: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.9b8: %Int.as.AddWith.impl.Op.type.543 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.d3a: <witness> = impl_witness imports.%AddWith.impl_witness_table.174, @Int.as.AddWith.impl.d0c(%int_32.be027e.1) [concrete]
// CHECK:STDOUT:   %AddWith.facet.06d: %AddWith.type.ff2 = facet_value %i32.72395b.1, (%AddWith.impl_witness.d3a) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.590: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32.72395b.1, %AddWith.facet.06d) [concrete]
// CHECK:STDOUT:   %.abe: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.590, %AddWith.facet.06d [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.e40: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%int_32.be027e.1) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.f9e: %Int.as.AddWith.impl.Op.type.e40 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.3df: <specific function> = specific_function %Int.as.AddWith.impl.Op.f9e, @Int.as.AddWith.impl.Op.1(%int_32.be027e.1) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %size.patt.223573.1: %pattern_type.a76 = ref_binding_pattern size [concrete = constants.%size.patt.223573.1]
// CHECK:STDOUT:   %size.var_patt.a9534f.1: %pattern_type.a76 = var_pattern %size.patt.223573.1 [concrete = constants.%size.var_patt.a9534f.1]
// CHECK:STDOUT:   %size.var.3df19b.1: ref %const.003 = var_storage %size.var_patt.a9534f.1 [concrete]
// CHECK:STDOUT:   %size.patt.223573.2: %pattern_type.a76 = ref_binding_pattern size [concrete = constants.%size.patt.223573.2]
// CHECK:STDOUT:   %size.var_patt.a9534f.2: %pattern_type.a76 = var_pattern %size.patt.223573.2 [concrete = constants.%size.var_patt.a9534f.2]
// CHECK:STDOUT:   %size.var.3df19b.2: ref %const.003 = var_storage %size.var_patt.a9534f.2 [concrete]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.7d7: @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.543) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.9b8)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.174 = impl_witness_table (%Core.import_ref.dcfa65.1, %Core.import_ref.7d7), @Int.as.AddWith.impl.d0c [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %G.decl: %G.type = fn_decl @G [concrete = constants.%G] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc23 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc23: type = type_literal constants.%i32.72395b.1 [concrete = constants.%i32.72395b.1]
// CHECK:STDOUT:     %.loc23: Core.Form = init_form %i32.loc23 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32.72395b.1 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32.72395b.1 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G() -> out %return.param: %i32.72395b.1 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Checked.ref: %Checked.type = name_ref Checked, file.%Checked.decl [concrete = constants.%Checked.generic]
// CHECK:STDOUT:   %f64: type = type_literal constants.%f64 [concrete = constants.%f64]
// CHECK:STDOUT:   %Checked: type = class_type @Checked, @Checked(constants.%f64) [concrete = constants.%Checked.aa4]
// CHECK:STDOUT:   %.loc24_28.1: ref %const.003 = specific_constant @Checked.%Size.loc13_9.1, @Checked(constants.%f64) [concrete = imports.%size.var.3df19b.1]
// CHECK:STDOUT:   %Size.ref.loc24: ref %const.003 = name_ref Size, %.loc24_28.1 [concrete = imports.%size.var.3df19b.1]
// CHECK:STDOUT:   %.loc24_28.2: ref %i32.72395b.1 = as_compatible %Size.ref.loc24 [concrete = constants.%size.var.bf384b.1]
// CHECK:STDOUT:   %.loc24_28.3: ref %i32.72395b.1 = converted %Size.ref.loc24, %.loc24_28.2 [concrete = constants.%size.var.bf384b.1]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc24_28.4: %i32.72395b.1 = acquire_value %.loc24_28.3 [concrete = constants.%int_8]
// CHECK:STDOUT:   %i32.loc24: type = type_literal constants.%i32.72395b.1 [concrete = constants.%i32.72395b.1]
// CHECK:STDOUT:   %a: %i32.72395b.1 = wrapper_binding a, %.loc24_28.4
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %a.patt: %pattern_type.d94 = value_binding_pattern a [concrete = constants.%a.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Take.ref: %Take.type = name_ref Take, file.%Take.decl [concrete = constants.%Take]
// CHECK:STDOUT:   %Template.ref: %Template.type = name_ref Template, file.%Template.decl [concrete = constants.%Template.generic]
// CHECK:STDOUT:   %i16: type = type_literal constants.%i16 [concrete = constants.%i16]
// CHECK:STDOUT:   %Template: type = class_type @Template, @Template(constants.%i16) [concrete = constants.%Template.452]
// CHECK:STDOUT:   %.loc25_28.1: ref %const.003 = specific_constant @Template.%Size.loc17_9.1, @Template(constants.%i16) [concrete = imports.%size.var.3df19b.2]
// CHECK:STDOUT:   %Size.ref.loc25: ref %const.003 = name_ref Size, %.loc25_28.1 [concrete = imports.%size.var.3df19b.2]
// CHECK:STDOUT:   %.loc25_28.2: ref %i32.72395b.1 = as_compatible %Size.ref.loc25 [concrete = constants.%size.var.bf384b.2]
// CHECK:STDOUT:   %.loc25_28.3: ref %i32.72395b.1 = converted %Size.ref.loc25, %.loc25_28.2 [concrete = constants.%size.var.bf384b.2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc25_28.4: %i32.72395b.1 = acquire_value %.loc25_28.3 [concrete = constants.%int_2]
// CHECK:STDOUT:   %Take.call: init %i32.72395b.1 = call %Take.ref(%.loc25_28.4)
// CHECK:STDOUT:   %a.ref: %i32.72395b.1 = name_ref a, %a
// CHECK:STDOUT:   %impl.elem1: %.abe = impl_witness_access constants.%AddWith.impl_witness.d3a, element1 [concrete = constants.%Int.as.AddWith.impl.Op.f9e]
// CHECK:STDOUT:   %bound_method.loc25_35.1: <bound method> = bound_method %Take.call, %impl.elem1
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.1(constants.%int_32.be027e.1) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.3df]
// CHECK:STDOUT:   %bound_method.loc25_35.2: <bound method> = bound_method %Take.call, %specific_fn
// CHECK:STDOUT:   %.loc25_33.1: %i32.72395b.1 = value_of_initializer %Take.call
// CHECK:STDOUT:   %.loc25_33.2: %i32.72395b.1 = converted %Take.call, %.loc25_33.1
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32.72395b.1 = call %bound_method.loc25_35.2(%.loc25_33.2, %a.ref)
// CHECK:STDOUT:   return %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- nested_alias_through_specific.carbon = $nested_alias_through_specific
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Outer.type: type = parameterized_class_name_type @Outer [concrete]
// CHECK:STDOUT:   %Outer.generic: %Outer.type = struct_value () [concrete]
// CHECK:STDOUT:   %OuterOfTemplate.type: type = parameterized_class_name_type @OuterOfTemplate [concrete]
// CHECK:STDOUT:   %OuterOfTemplate.generic: %OuterOfTemplate.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_32.be027e.1: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32.72395b.1: type = class_type @Int, @Int(%int_32.be027e.1) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32.72395b.1 [concrete]
// CHECK:STDOUT:   %.0b3: Core.Form = init_form %i32.72395b.1 [concrete]
// CHECK:STDOUT:   %return.param_patt.299: %pattern_type.d94 = out_param_pattern [concrete]
// CHECK:STDOUT:   %return.patt.6fa: %pattern_type.d94 = return_slot_pattern %return.param_patt.299, %i32.72395b.1 [concrete]
// CHECK:STDOUT:   %Take.type: type = fn_type @Take [concrete]
// CHECK:STDOUT:   %Take: %Take.type = struct_value () [concrete]
// CHECK:STDOUT:   %G.type: type = fn_type @G [concrete]
// CHECK:STDOUT:   %G: %G.type = struct_value () [concrete]
// CHECK:STDOUT:   %a.patt: %pattern_type.d94 = value_binding_pattern a [concrete]
// CHECK:STDOUT:   %int_64: Core.IntLiteral = int_value 64 [concrete]
// CHECK:STDOUT:   %i64: type = class_type @Int, @Int(%int_64) [concrete]
// CHECK:STDOUT:   %Outer.23d: type = class_type @Outer, @Outer(%i64) [concrete]
// CHECK:STDOUT:   %const.003: type = const_type %i32.72395b.1 [concrete]
// CHECK:STDOUT:   %pattern_type.a76: type = pattern_type %const.003 [concrete]
// CHECK:STDOUT:   %size.patt.223573.1: %pattern_type.a76 = ref_binding_pattern size [concrete]
// CHECK:STDOUT:   %size.var_patt.a9534f.1: %pattern_type.a76 = var_pattern %size.patt.223573.1 [concrete]
// CHECK:STDOUT:   %size.var.bf384b.1: ref %i32.72395b.1 = var_storage imports.%size.var_patt.a9534f.1 [concrete]
// CHECK:STDOUT:   %int_8: %i32.72395b.1 = int_value 8 [concrete]
// CHECK:STDOUT:   %int_16: Core.IntLiteral = int_value 16 [concrete]
// CHECK:STDOUT:   %i16: type = class_type @Int, @Int(%int_16) [concrete]
// CHECK:STDOUT:   %OuterOfTemplate.6bb: type = class_type @OuterOfTemplate, @OuterOfTemplate(%i16) [concrete]
// CHECK:STDOUT:   %size.patt.223573.2: %pattern_type.a76 = ref_binding_pattern size [concrete]
// CHECK:STDOUT:   %size.var_patt.a9534f.2: %pattern_type.a76 = var_pattern %size.patt.223573.2 [concrete]
// CHECK:STDOUT:   %size.var.bf384b.2: ref %i32.72395b.1 = var_storage imports.%size.var_patt.a9534f.2 [concrete]
// CHECK:STDOUT:   %int_2: %i32.72395b.1 = int_value 2 [concrete]
// CHECK:STDOUT:   %AddWith.type.ff2: type = facet_type <@AddWith, @AddWith(%i32.72395b.1)> [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.543: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%N) [symbolic]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.9b8: %Int.as.AddWith.impl.Op.type.543 = struct_value () [symbolic]
// CHECK:STDOUT:   %AddWith.impl_witness.d3a: <witness> = impl_witness imports.%AddWith.impl_witness_table.174, @Int.as.AddWith.impl.d0c(%int_32.be027e.1) [concrete]
// CHECK:STDOUT:   %AddWith.facet.06d: %AddWith.type.ff2 = facet_value %i32.72395b.1, (%AddWith.impl_witness.d3a) [concrete]
// CHECK:STDOUT:   %AddWith.WithSelf.Op.type.590: type = fn_type @AddWith.WithSelf.Op, @AddWith.WithSelf(%i32.72395b.1, %AddWith.facet.06d) [concrete]
// CHECK:STDOUT:   %.abe: type = fn_type_with_self_type %AddWith.WithSelf.Op.type.590, %AddWith.facet.06d [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.type.e40: type = fn_type @Int.as.AddWith.impl.Op.1, @Int.as.AddWith.impl.d0c(%int_32.be027e.1) [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.f9e: %Int.as.AddWith.impl.Op.type.e40 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.specific_fn.3df: <specific function> = specific_function %Int.as.AddWith.impl.Op.f9e, @Int.as.AddWith.impl.Op.1(%int_32.be027e.1) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %size.patt.223573.1: %pattern_type.a76 = ref_binding_pattern size [concrete = constants.%size.patt.223573.1]
// CHECK:STDOUT:   %size.var_patt.a9534f.1: %pattern_type.a76 = var_pattern %size.patt.223573.1 [concrete = constants.%size.var_patt.a9534f.1]
// CHECK:STDOUT:   %size.var.3df19b.1: ref %const.003 = var_storage %size.var_patt.a9534f.1 [concrete]
// CHECK:STDOUT:   %size.patt.223573.2: %pattern_type.a76 = ref_binding_pattern size [concrete = constants.%size.patt.223573.2]
// CHECK:STDOUT:   %size.var_patt.a9534f.2: %pattern_type.a76 = var_pattern %size.patt.223573.2 [concrete = constants.%size.var_patt.a9534f.2]
// CHECK:STDOUT:   %size.var.3df19b.2: ref %const.003 = var_storage %size.var_patt.a9534f.2 [concrete]
// CHECK:STDOUT:   %Core.import_ref.dcfa65.1 = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, unloaded
// CHECK:STDOUT:   %Core.import_ref.7d7: @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op.type (%Int.as.AddWith.impl.Op.type.543) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AddWith.impl.d0c.%Int.as.AddWith.impl.Op (constants.%Int.as.AddWith.impl.Op.9b8)]
// CHECK:STDOUT:   %AddWith.impl_witness_table.174 = impl_witness_table (%Core.import_ref.dcfa65.1, %Core.import_ref.7d7), @Int.as.AddWith.impl.d0c [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: file {
// CHECK:STDOUT:   %G.decl: %G.type = fn_decl @G [concrete = constants.%G] {
// CHECK:STDOUT:     %return.param_patt: %pattern_type.d94 = out_param_pattern [concrete = constants.%return.param_patt.299]
// CHECK:STDOUT:     %return.patt: %pattern_type.d94 = return_slot_pattern %return.param_patt, %i32.loc32 [concrete = constants.%return.patt.6fa]
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     %i32.loc32: type = type_literal constants.%i32.72395b.1 [concrete = constants.%i32.72395b.1]
// CHECK:STDOUT:     %.loc32: Core.Form = init_form %i32.loc32 [concrete = constants.%.0b3]
// CHECK:STDOUT:     %return.param: ref %i32.72395b.1 = out_param call_param0
// CHECK:STDOUT:     %return: ref %i32.72395b.1 = return_slot %return.param
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @G() -> out %return.param: %i32.72395b.1 {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %Outer.ref: %Outer.type = name_ref Outer, file.%Outer.decl [concrete = constants.%Outer.generic]
// CHECK:STDOUT:   %i64: type = type_literal constants.%i64 [concrete = constants.%i64]
// CHECK:STDOUT:   %Outer: type = class_type @Outer, @Outer(constants.%i64) [concrete = constants.%Outer.23d]
// CHECK:STDOUT:   %.loc33_26.1: ref %const.003 = specific_constant @Outer.%Size.loc18_9.1, @Outer(constants.%i64) [concrete = imports.%size.var.3df19b.1]
// CHECK:STDOUT:   %Size.ref.loc33: ref %const.003 = name_ref Size, %.loc33_26.1 [concrete = imports.%size.var.3df19b.1]
// CHECK:STDOUT:   %.loc33_26.2: ref %i32.72395b.1 = as_compatible %Size.ref.loc33 [concrete = constants.%size.var.bf384b.1]
// CHECK:STDOUT:   %.loc33_26.3: ref %i32.72395b.1 = converted %Size.ref.loc33, %.loc33_26.2 [concrete = constants.%size.var.bf384b.1]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc33_26.4: %i32.72395b.1 = acquire_value %.loc33_26.3 [concrete = constants.%int_8]
// CHECK:STDOUT:   %i32.loc33: type = type_literal constants.%i32.72395b.1 [concrete = constants.%i32.72395b.1]
// CHECK:STDOUT:   %a: %i32.72395b.1 = wrapper_binding a, %.loc33_26.4
// CHECK:STDOUT:   name_binding_decl {
// CHECK:STDOUT:     %a.patt: %pattern_type.d94 = value_binding_pattern a [concrete = constants.%a.patt]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Take.ref: %Take.type = name_ref Take, file.%Take.decl [concrete = constants.%Take]
// CHECK:STDOUT:   %OuterOfTemplate.ref: %OuterOfTemplate.type = name_ref OuterOfTemplate, file.%OuterOfTemplate.decl [concrete = constants.%OuterOfTemplate.generic]
// CHECK:STDOUT:   %i16: type = type_literal constants.%i16 [concrete = constants.%i16]
// CHECK:STDOUT:   %OuterOfTemplate: type = class_type @OuterOfTemplate, @OuterOfTemplate(constants.%i16) [concrete = constants.%OuterOfTemplate.6bb]
// CHECK:STDOUT:   %.loc34_35.1: ref %const.003 = specific_constant @OuterOfTemplate.%Size.loc26_9.1, @OuterOfTemplate(constants.%i16) [concrete = imports.%size.var.3df19b.2]
// CHECK:STDOUT:   %Size.ref.loc34: ref %const.003 = name_ref Size, %.loc34_35.1 [concrete = imports.%size.var.3df19b.2]
// CHECK:STDOUT:   %.loc34_35.2: ref %i32.72395b.1 = as_compatible %Size.ref.loc34 [concrete = constants.%size.var.bf384b.2]
// CHECK:STDOUT:   %.loc34_35.3: ref %i32.72395b.1 = converted %Size.ref.loc34, %.loc34_35.2 [concrete = constants.%size.var.bf384b.2]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc34_35.4: %i32.72395b.1 = acquire_value %.loc34_35.3 [concrete = constants.%int_2]
// CHECK:STDOUT:   %Take.call: init %i32.72395b.1 = call %Take.ref(%.loc34_35.4)
// CHECK:STDOUT:   %a.ref: %i32.72395b.1 = name_ref a, %a
// CHECK:STDOUT:   %impl.elem1: %.abe = impl_witness_access constants.%AddWith.impl_witness.d3a, element1 [concrete = constants.%Int.as.AddWith.impl.Op.f9e]
// CHECK:STDOUT:   %bound_method.loc34_42.1: <bound method> = bound_method %Take.call, %impl.elem1
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem1, @Int.as.AddWith.impl.Op.1(constants.%int_32.be027e.1) [concrete = constants.%Int.as.AddWith.impl.Op.specific_fn.3df]
// CHECK:STDOUT:   %bound_method.loc34_42.2: <bound method> = bound_method %Take.call, %specific_fn
// CHECK:STDOUT:   %.loc34_40.1: %i32.72395b.1 = value_of_initializer %Take.call
// CHECK:STDOUT:   %.loc34_40.2: %i32.72395b.1 = converted %Take.call, %.loc34_40.1
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call: init %i32.72395b.1 = call %bound_method.loc34_42.2(%.loc34_40.2, %a.ref)
// CHECK:STDOUT:   return %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
