// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/assign.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/assign.carbon

// ============================================================================
// An assignment to a C++ class, struct or union calls the `operator=` that
// C++ overload resolution selects.
// ============================================================================

// --- converting.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Cell {
  int value;
  auto operator=(int n) -> Cell&;
};
''';

fn F(ref c: Cpp.Cell, n: i32) {
  //@dump-sem-ir-begin
  c = 42;
  c = n;
  //@dump-sem-ir-end
}

// --- copy_and_move.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  C(C&&);
  auto operator=(const C&) -> C&;
  auto operator=(C&&) -> C&;
  ~C();
  static auto Make() -> C;
};
''';

// A value and a variable select copy assignment. A temporary selects move
// assignment.
fn F(ref a: Cpp.C, value: Cpp.C, ref variable: Cpp.C) {
  //@dump-sem-ir-begin
  a = value;
  a = variable;
  a = Cpp.C.Make();
  //@dump-sem-ir-end
}

// --- move_only.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct M {
  M(M&&);
  auto operator=(M&&) -> M&;
  ~M();
  static auto Make() -> M;
};
''';

fn F(ref a: Cpp.M) {
  a = Cpp.M.Make();
}

// --- ref_qualified.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct R {
  auto operator=(const R&) & -> R&;
};
''';

fn F(ref a: Cpp.R, b: Cpp.R) {
  a = b;
}

// --- implicit.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct P {
  int x;
  int y;
};
''';

// A struct that declares no `operator=` has an implicit one.
fn F(ref a: Cpp.P, b: Cpp.P) {
  //@dump-sem-ir-begin
  a = b;
  //@dump-sem-ir-end
}

// --- other_class.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct B {};
struct A {
  auto operator=(const B&) -> A&;
};
''';

fn F(ref a: Cpp.A, b: Cpp.B) {
  a = b;
}

// --- const_right_operand.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  auto operator=(const C&) -> C&;
};
''';

fn F(ref a: Cpp.C, b: const Cpp.C) {
  a = b;
}

// --- non_const_reference_parameter.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct NC {
  auto operator=(NC&) -> NC&;
};
''';

// A variable binds to `NC&`.
fn F(ref a: Cpp.NC, ref b: Cpp.NC) {
  a = b;
}

// --- explicit_conversion.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct N {
  int n;
  static auto Make() -> N;
};
''';

class Wrapper {
  impl as Core.ImplicitAs(Cpp.N) {
    fn Convert(unused self) -> Cpp.N { return Cpp.N.Make(); }
  }
}

// C++ is given the converted operand, a `Cpp.N`.
fn F(ref a: Cpp.N, w: Wrapper) {
  a = w as Cpp.N;
}

// --- member_of_union.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Trivial {
  int n;
};
struct NonTrivial {
  auto operator=(const NonTrivial&) -> NonTrivial&;
};
union U {
  Trivial t;
  NonTrivial s;
  int i;
};
''';

// A member of class type is assigned with its `operator=`. For `t` that is
// the implicit one, which copies its bytes. For `s` the assignment is valid
// only while `s` is the active member, as in C++, and it does not make `s`
// the active member. `i` is not a class and is assigned directly.
fn F(ref u: Cpp.U, t: Cpp.Trivial, s: Cpp.NonTrivial) {
  //@dump-sem-ir-begin
  u.t = t;
  u.s = s;
  u.i = 1;
  //@dump-sem-ir-end
}

// --- union_member_made_active_by_initialization.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct NonTrivial {
  auto operator=(const NonTrivial&) -> NonTrivial&;
};
union U {
  NonTrivial s;
  int i;
};
''';

// Initializing the union from a struct literal makes `s` its active member.
fn F(s: Cpp.NonTrivial) {
  var unused u: Cpp.U = {.s = s};
}

// --- carbon_impl_where_cpp_has_no_candidate.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct N {
  int n;
};
''';

impl Cpp.N as Core.AssignWith(bool) {
  fn Op(ref self, other: bool) { self.n = if other then 1 else 0; }
}

impl Cpp.N as Core.AssignWith((i32, i32)) {
  fn Op(ref self, other: (i32, i32)) { self.n = other.0; }
}

// C++ has no `operator=` of `N` that takes a `bool`. A tuple object is offered
// to C++ as a braced list of its elements, and `N` has one field, so no
// `operator=` of `N` is viable for a list of two either. The Carbon impl is
// called for both.
fn F(ref a: Cpp.N, t: (i32, i32)) {
  //@dump-sem-ir-begin
  a = true;
  a = t;
  //@dump-sem-ir-end
}

// ============================================================================
// A tuple or struct literal on the right is a braced initializer list in C++:
// a temporary of the class is built from it and assigned.
// ============================================================================

// --- fail_todo_struct_literal_to_aggregate.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
// CHECK:STDERR:        ╭─┤ fail_todo_struct_literal_to_aggregate.carbon:[[@LINE+16]]:8
// CHECK:STDERR: ->     │ struct P {
// CHECK:STDERR:        ·        ┳
// CHECK:STDERR:        ·        ┗━━┫ error: cannot implicitly convert expression of type
// CHECK:STDERR:        ·        │  ┃        `{.x: Core.IntLiteral, .y: Core.IntLiteral}` to `Cpp.P`
// CHECK:STDERR:        ·        │  ┃        [ConversionFailure]
// CHECK:STDERR:        ·        ╰────┤ initializing function parameter [InCallToFunctionParam]
// CHECK:STDERR:        ·        ╰──────┤ type `{.x: Core.IntLiteral, .y: Core.IntLiteral}` does not
// CHECK:STDERR:        ·               │ implement interface `Core.ImplicitAs(Cpp.P)`
// CHECK:STDERR:        ·               │ [MissingImplInMemberAccessInContext]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   a = {.x = 1, .y = 2};
// CHECK:STDERR:        ·       ────────┬───────
// CHECK:STDERR:        ·               ╰──┤ argument passed here [InCallArgForVarParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
struct P {
  int x;
  int y;
};
''';

// TODO: C++ accepts the braced initializer list, and Carbon cannot build the
// temporary yet: a struct literal does not convert to an imported C++ class
// that has fields (`fail_todo_aggregate_from_struct.carbon` in
// `impls/implicit_as.carbon`). The implicit move `operator=` is selected, and
// its `P&&` parameter is a `var` parameter, which is initialized at the
// parameter's location: the error is at the C++ class, and a note marks the
// right operand.
fn F(ref a: Cpp.P) {
  a = {.x = 1, .y = 2};
}

// --- empty_struct_literal.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Empty {};
''';

fn F(ref e: Cpp.Empty) {
  //@dump-sem-ir-begin
  e = {};
  //@dump-sem-ir-end
}

// --- tuple_literal.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Pt {
  Pt(int x, int y);
  auto operator=(const Pt&) -> Pt&;
};
''';

fn F(ref p: Cpp.Pt) {
  //@dump-sem-ir-begin
  p = (1, 2);
  //@dump-sem-ir-end
}

// --- struct_literal_to_union.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
union IntOrFloat {
  int a;
  float b;
};
''';

fn F(ref u: Cpp.IntOrFloat) {
  //@dump-sem-ir-begin
  u = {.a = 1};
  //@dump-sem-ir-end
}

// ============================================================================
// Assigned directly: the left operand is initialized over from the right
// operand, and no `operator=` is called.
// ============================================================================

// --- enum_is_assigned_directly.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
enum E : short { a, b };
''';

fn F(ref e: Cpp.E) {
  //@dump-sem-ir-begin
  e = Cpp.E.b;
  //@dump-sem-ir-end
}

// --- fail_adapter_is_assigned_directly.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  auto operator=(const C&) -> C&;
};
''';

class W {
  extend adapt Cpp.C;
}

// The type of `a` is a Carbon class, so no C++ `operator=` is looked up for it.
// The assignment is the direct one, which copies `b`, and an adapter does not
// get the `Core.Copy` impl of the class that it adapts.
fn F(ref a: W, b: W) {
  // CHECK:STDERR:        ╭─┤ fail_adapter_is_assigned_directly.carbon:[[@LINE+8]]:7
  // CHECK:STDERR: ->     │   a = b;
  // CHECK:STDERR:        ·       ┳
  // CHECK:STDERR:        ·       ┗━━┫ error: cannot copy value of type `W` [CopyOfUncopyableType]
  // CHECK:STDERR:        ·       ╰────┤ type `W` does not implement interface `Core.Copy`
  // CHECK:STDERR:        ·            │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  a = b;
}

// --- todo_symbolic_right_operand_is_assigned_directly.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  auto operator=(const C&) -> C&;
};
''';

// TODO: `Cpp.C` is not known to implement `Core.AssignWith(T)` here, so the
// design rejects this assignment. It is performed directly: `t` is converted to
// `Cpp.C` and `c` is initialized over, with no `operator=` called.
fn F[T: Core.ImplicitAs(Cpp.C)](ref c: Cpp.C, t: T) {
  //@dump-sem-ir-begin
  c = t;
  //@dump-sem-ir-end
}

// --- todo_generic_type_parameter_is_assigned_directly.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  auto operator=(const C&) -> C&;
};
''';

// TODO: `T` is not required to implement `Core.AssignWith(T)`, so the design
// rejects this assignment. It is performed directly, also when `T` is `Cpp.C`:
// `dst` is initialized over with a copy of `src`, with no `operator=` called.
// With `T: Core.Assign`, `C::operator=` is called (`impls/assign_with.carbon`).
fn CopyInto[T: Core.Copy](ref dst: T, src: T) {
  //@dump-sem-ir-begin
  dst = src;
  //@dump-sem-ir-end
}

fn F(ref a: Cpp.C, b: Cpp.C) {
  CopyInto(ref a, b);
}

// --- template_dependent_calls_operator.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  auto operator=(const C&) -> C&;
};
''';

// The type of `dst` is template-dependent, so the assignment is decided when
// the template is instantiated. In the specific for `Cpp.C` it calls
// `C::operator=`, as concrete code does.
fn AssignTemplate[template T: type](ref dst: T, src: T) {
  //@dump-sem-ir-begin
  dst = src;
  //@dump-sem-ir-end
}

fn F(ref a: Cpp.C, b: Cpp.C) {
  AssignTemplate(ref a, b);
}

// --- template_right_operand_only.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Cell {
  int value;
  auto operator=(int n) -> Cell&;
};
''';

// Only the right operand is template-dependent. The specific for `i32` calls
// `Cell::operator=(int)`.
fn AssignFrom[template U: type](ref dst: Cpp.Cell, src: U) {
  //@dump-sem-ir-begin
  dst = src;
  //@dump-sem-ir-end
}

fn F(ref c: Cpp.Cell, n: i32) {
  AssignFrom(ref c, n);
}

// --- template_converting_operator.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Source {
  int value;
};
struct Target {
  int value;
  auto operator=(const Source& s) -> Target&;
};
''';

// Both operands are template-dependent and of different types. The specific
// calls the converting `Target::operator=`.
fn AssignFrom[template T: type, template U: type](ref dst: T, src: U) {
  //@dump-sem-ir-begin
  dst = src;
  //@dump-sem-ir-end
}

fn F(ref t: Cpp.Target, s: Cpp.Source) {
  AssignFrom(ref t, s);
}

// --- template_temporary_right_operand_move_assigns.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  C(C&&);
  auto operator=(const C&) -> C&;
  auto operator=(C&&) -> C&;
  ~C();
  static auto Make() -> C;
};
''';

// The right operand is a temporary in the specific, so the specific selects
// move assignment, as concrete code does in `copy_and_move.carbon`.
fn AssignMade[template T: type](ref dst: T) {
  //@dump-sem-ir-begin
  dst = T.Make();
  //@dump-sem-ir-end
}

fn F(ref a: Cpp.C) {
  AssignMade(ref a);
}

// --- template_by_value_operator.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct V {
  V(const V&);
  V(V&&);
  auto operator=(V) -> V&;
  ~V();
  static auto Make() -> V;
};
''';

class Holder {
  var v: Cpp.V;
}

// `operator=` takes its parameter by value. In the first template the right
// operand is made in the specific; in the second it is made by a call that
// does not depend on the template, whose storage is a result of the action.
fn AssignMade[template T: type](ref dst: T) {
  //@dump-sem-ir-begin
  dst = T.Make();
  //@dump-sem-ir-end
}

fn AssignMadeV[template T: type](ref t: T) {
  //@dump-sem-ir-begin
  t.v = Cpp.V.Make();
  //@dump-sem-ir-end
}

fn F(ref a: Cpp.V, ref h: Holder) {
  AssignMade(ref a);
  AssignMadeV(ref h);
}

// --- template_builtin_left_operand.carbon

library "[[@TEST_NAME]]";

// Only the right operand is template-dependent and the left one is an `i32`.
// The specific for `i32` calls the `Core.AssignWith` impl of `i32`, as concrete
// code does.
fn AssignInt[template U: type](ref n: i32, x: U) {
  //@dump-sem-ir-begin
  n = x;
  //@dump-sem-ir-end
}

fn F(ref n: i32, m: i32) {
  AssignInt(ref n, m);
}

// --- fail_template_deleted_on_instantiation.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct D {
  auto operator=(const D&) -> D& = delete;
};
''';

fn AssignTemplate[template T: type](ref dst: T, src: T) {
  dst = src;
}

fn F(ref a: Cpp.D, b: Cpp.D) {
  // CHECK:STDERR:        ╭─┤ fail_template_deleted_on_instantiation.carbon:[[@LINE+16]]:3
  // CHECK:STDERR:        │   auto operator=(const D&) -> D& = delete;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function has been explicitly deleted [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │   dst = src;
  // CHECK:STDERR:        ·       ┬
  // CHECK:STDERR:        ·       ╰──┤ overload resolution selected deleted operator '='
  // CHECK:STDERR:        ·          │ [CppInteropParseError]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   AssignTemplate(ref a, b);
  // CHECK:STDERR:        ·   ━━━━━━━┳━━━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: unable to monomorphize specific `AssignTemplate(Cpp.D)`
  // CHECK:STDERR:        ·             ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  AssignTemplate(ref a, b);
}

// --- fail_template_no_candidate_on_instantiation.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct N {
  int n;
};
''';

// No C++ `operator=` takes a `bool`, and there is no Carbon impl.
fn AssignFrom[template U: type](ref dst: Cpp.N, src: U) {
  dst = src;
}

fn F(ref a: Cpp.N) {
  // CHECK:STDERR:        ╭─┤ fail_template_no_candidate_on_instantiation.carbon:[[@LINE+13]]:3
  // CHECK:STDERR:        │   dst = src;
  // CHECK:STDERR:        ·   ┬────────
  // CHECK:STDERR:        ·   ╰──┤ cannot access member of interface `Core.AssignWith(bool)` in type `Cpp.N`
  // CHECK:STDERR:        ·      │ that does not implement that interface
  // CHECK:STDERR:        ·      │ [MissingImplInMemberAccess]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   AssignFrom(ref a, true);
  // CHECK:STDERR:        ·   ━━━━━┳━━━━
  // CHECK:STDERR:        ·        ┗━━┫ error: unable to monomorphize specific `AssignFrom(bool)`
  // CHECK:STDERR:        ·           ┃        [ResolvingSpecificHere]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  AssignFrom(ref a, true);
}

// --- carbon_type_with_cpp_member_is_assigned_directly.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  auto operator=(const C&) -> C&;
};
''';

class Holder {
  var c: Cpp.C;
}

// The left operand is a Carbon struct, tuple or class, so no C++ `operator=` is
// looked up for the statement. Its member of type `Cpp.C` is initialized over
// with a copy of `c`, and the `operator=` of `C` is not called.
fn F(ref s: {.c: Cpp.C}, ref t: (Cpp.C, i32), ref h: Holder, c: Cpp.C) {
  //@dump-sem-ir-begin
  s = {.c = c};
  t = (c, 1);
  h = {.c = c};
  //@dump-sem-ir-end
}

// --- carbon_class_seen_by_cpp_is_assigned_directly.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
template<typename T> struct Box {
  T value;
};
''';

class Point {
  var x: i32;
  var y: i32;
}

// `Point` is a template argument of `Box`, so C++ has a declaration of it. It
// is still a Carbon class.
fn F(ref b: Cpp.Box(Point), ref p: Point) {
  //@dump-sem-ir-begin
  p = {.x = 1, .y = 2};
  b.value = {.x = 3, .y = 4};
  //@dump-sem-ir-end
}

// ============================================================================
// Errors.
// ============================================================================

// --- fail_deleted.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct D {
  auto operator=(const D&) -> D& = delete;
};
''';

fn F(ref a: Cpp.D, b: Cpp.D) {
  // CHECK:STDERR:        ╭─┤ fail_deleted.carbon:[[@LINE+11]]:5
  // CHECK:STDERR:        │   auto operator=(const D&) -> D& = delete;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function has been explicitly deleted [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   a = b;
  // CHECK:STDERR:        ·     ┳
  // CHECK:STDERR:        ·     ┗━━┫ error: overload resolution selected deleted operator '='
  // CHECK:STDERR:        ·        ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  a = b;
}

// --- fail_implicitly_deleted.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct K {
  const int n;
};
''';

// A `const` member deletes the implicit `operator=`.
fn F(ref a: Cpp.K, b: Cpp.K) {
  // CHECK:STDERR:        ╭─┤ fail_implicitly_deleted.carbon:[[@LINE+13]]:5
  // CHECK:STDERR:        │ struct K {
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function (the implicit copy assignment operator) has been
  // CHECK:STDERR:        ·           │ implicitly deleted
  // CHECK:STDERR:        ·           │ [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   a = b;
  // CHECK:STDERR:        ·     ┳
  // CHECK:STDERR:        ·     ┗━━┫ error: overload resolution selected deleted operator '='
  // CHECK:STDERR:        ·        ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  a = b;
}

// --- fail_move_only_from_variable.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct M {
  M(M&&);
  auto operator=(M&&) -> M&;
  ~M();
};
''';

fn F(ref a: Cpp.M, ref b: Cpp.M) {
  // CHECK:STDERR:        ╭─┤ fail_move_only_from_variable.carbon:[[@LINE+19]]:5
  // CHECK:STDERR:        │ struct M {
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function (the implicit copy assignment operator) has been
  // CHECK:STDERR:        ·           │ implicitly deleted
  // CHECK:STDERR:        ·           │ [CppInteropParseNote]
  // CHECK:STDERR:        │   M(M&&);
  // CHECK:STDERR:        │   auto operator=(M&&) -> M&;
  // CHECK:STDERR:        ·        ┬         ─┬─
  // CHECK:STDERR:        ·        ╰─────────────┤ candidate function not viable [CppInteropParseNote]
  // CHECK:STDERR:        ·                   ╰────┤ expects an rvalue for 1st argument
  // CHECK:STDERR:        ·                        │ [CppInteropParseNoteReason]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   a = b;
  // CHECK:STDERR:        ·     ┳
  // CHECK:STDERR:        ·     ┗━━┫ error: overload resolution selected deleted operator '='
  // CHECK:STDERR:        ·        ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  a = b;
}

// --- fail_non_const_reference_parameter_from_value.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct NC {
  auto operator=(NC&) -> NC&;
};
''';

// A value is a `const` object in C++ and does not bind to `NC&`.
fn F(ref a: Cpp.NC, b: Cpp.NC) {
  // CHECK:STDERR:        ╭─┤ fail_non_const_reference_parameter_from_value.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   a = b;
  // CHECK:STDERR:        ·   ┳━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot access member of interface `Core.AssignWith(Cpp.NC)` in
  // CHECK:STDERR:        ·      ┃        type `Cpp.NC` that does not implement that interface
  // CHECK:STDERR:        ·      ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  a = b;
}

// --- fail_private.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
class V {
 private:
  auto operator=(const V&) -> V&;
};
''';

fn F(ref a: Cpp.V, b: Cpp.V) {
  // CHECK:STDERR:        ╭─┤ fail_private.carbon:[[@LINE+11]]:3
  // CHECK:STDERR:        │   auto operator=(const V&) -> V&;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ declared here [ClassMemberDeclaration]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   a = b;
  // CHECK:STDERR:        ·   ━━┳━━
  // CHECK:STDERR:        ·     ┗━━┫ error: cannot access private member `<C++ operator>` of type `Cpp.V`
  // CHECK:STDERR:        ·        ┃        [ClassInvalidMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  a = b;
}

// --- fail_ambiguous.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct G {
  auto operator=(long) -> G&;
  auto operator=(unsigned) -> G&;
};
''';

fn F(ref a: Cpp.G, n: i32) {
  // CHECK:STDERR:        ╭─┤ fail_ambiguous.carbon:[[@LINE+15]]:5
  // CHECK:STDERR:        │   auto operator=(long) -> G&;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        │   auto operator=(unsigned) -> G&;
  // CHECK:STDERR:        ·        ┬
  // CHECK:STDERR:        ·        ╰──┤ candidate function [CppInteropParseNote]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   a = n;
  // CHECK:STDERR:        ·     ┳
  // CHECK:STDERR:        ·     ┗━━┫ error: use of overloaded operator '=' is ambiguous (with operand types
  // CHECK:STDERR:        ·        ┃        'G' and 'int')
  // CHECK:STDERR:        ·        ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  a = n;
}

// --- fail_no_candidate.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct N {
  int n;
};
''';

// No C++ `operator=` takes a `bool`, and there is no Carbon impl.
fn F(ref a: Cpp.N) {
  // CHECK:STDERR:        ╭─┤ fail_no_candidate.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   a = true;
  // CHECK:STDERR:        ·   ┳━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot access member of interface `Core.AssignWith(bool)` in type
  // CHECK:STDERR:        ·      ┃        `Cpp.N` that does not implement that interface
  // CHECK:STDERR:        ·      ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  a = true;
}

// --- fail_todo_carbon_conversion_is_not_applied.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct N {
  int n;
  static auto Make() -> N;
};
''';

class Wrapper {
  impl as Core.ImplicitAs(Cpp.N) {
    fn Convert(unused self) -> Cpp.N { return Cpp.N.Make(); }
  }
}

// TODO: `w` converts to `Cpp.N` through a Carbon impl. C++ decides which right
// operands are accepted, and to C++ `Wrapper` is a class with no conversion to
// `N`, so no `operator=` is viable. `a = w as Cpp.N;` works.
fn F(ref a: Cpp.N, w: Wrapper) {
  // CHECK:STDERR:        ╭─┤ fail_todo_carbon_conversion_is_not_applied.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   a = w;
  // CHECK:STDERR:        ·   ┳━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot access member of interface `Core.AssignWith(Wrapper)` in
  // CHECK:STDERR:        ·      ┃        type `Cpp.N` that does not implement that interface
  // CHECK:STDERR:        ·      ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  a = w;
}

// --- fail_tuple_object_that_cpp_does_not_accept.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct N {
  int n;
};
''';

// A tuple object is offered to C++ as a braced list of its elements. `N` has
// one field, so no `operator=` of `N` is viable for a list of two, and there is
// no Carbon impl.
fn F(ref a: Cpp.N, t: (i32, i32)) {
  // CHECK:STDERR:        ╭─┤ fail_tuple_object_that_cpp_does_not_accept.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   a = t;
  // CHECK:STDERR:        ·   ┳━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot access member of interface `Core.AssignWith((i32, i32))` in
  // CHECK:STDERR:        ·      ┃        type `Cpp.N` that does not implement that interface
  // CHECK:STDERR:        ·      ┃        [MissingImplInMemberAccess]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  a = t;
}

// --- fail_const_left_operand.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Cell {
  auto operator=(int n) -> Cell&;
};
''';

// The left operand is diagnosed before any `operator=` is looked up, and the
// assignment is not checked further, so there is one error.
fn F(c: const Cpp.Cell*) {
  // CHECK:STDERR:        ╭─┤ fail_const_left_operand.carbon:[[@LINE+6]]:3
  // CHECK:STDERR: ->     │   *c = 42;
  // CHECK:STDERR:        ·   ━┳
  // CHECK:STDERR:        ·    ┗━━┫ error: expression is not assignable [AssignmentToNonAssignable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  *c = 42;
}

// --- fail_const_left_operand_initializing_right.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Cell {
  ~Cell();
  auto operator=(const Cell& other) -> Cell&;
};
auto MakeCell() -> Cell;
''';

// The right operand initializes a temporary with a destructor. The left operand
// is diagnosed, and the right operand is not converted.
fn F(c: const Cpp.Cell*) {
  // CHECK:STDERR:        ╭─┤ fail_const_left_operand_initializing_right.carbon:[[@LINE+6]]:3
  // CHECK:STDERR: ->     │   *c = Cpp.MakeCell();
  // CHECK:STDERR:        ·   ━┳
  // CHECK:STDERR:        ·    ┗━━┫ error: expression is not assignable [AssignmentToNonAssignable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  *c = Cpp.MakeCell();
}

// --- fail_incomplete_left_operand.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
class Fwd;
''';

// The class is incomplete, so looking up its `operator=` is diagnosed as a
// lookup with an incomplete operand type.
fn F(p: Cpp.Fwd*, q: Cpp.Fwd*) {
  // CHECK:STDERR:        ╭─┤ fail_incomplete_left_operand.carbon:[[@LINE+11]]:3
  // CHECK:STDERR:        │ class Fwd;
  // CHECK:STDERR:        ·       ┬
  // CHECK:STDERR:        ·       ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   *p = *q;
  // CHECK:STDERR:        ·   ━━┳━━━━
  // CHECK:STDERR:        ·     ┗━━┫ error: looking up a C++ operator with incomplete operand type `Cpp.Fwd`
  // CHECK:STDERR:        ·        ┃        [IncompleteOperandTypeInCppOperatorLookup]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  *p = *q;
}

// --- fail_carbon_class_seen_by_cpp_without_copy.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
template<typename T> struct Box {
  T value;
};
''';

class Point {
  var x: i32;
  var y: i32;
}

// `Point` does not implement `Core.Copy`. The copy assignment that C++ would
// give its declaration of `Point` is not used.
fn F(ref b: Cpp.Box(Point), q: Point) {
  // CHECK:STDERR:        ╭─┤ fail_carbon_class_seen_by_cpp_without_copy.carbon:[[@LINE+8]]:13
  // CHECK:STDERR: ->     │   b.value = q;
  // CHECK:STDERR:        ·             ┳
  // CHECK:STDERR:        ·             ┗━━┫ error: cannot copy value of type `Point` [CopyOfUncopyableType]
  // CHECK:STDERR:        ·             ╰────┤ type `Point` does not implement interface `Core.Copy`
  // CHECK:STDERR:        ·                  │ [MissingImplInMemberAccessInContext]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  b.value = q;
}

// CHECK:STDOUT: --- converting.carbon = $converting
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Cell: type = class_type @Cell [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %int_42.20e: Core.IntLiteral = int_value 42 [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type: type = fn_type @operator_Equal__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk: %operator_Equal__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_42.20e, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_42.db5: %i32 = int_value 42 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl: %operator_Equal__carbon_thunk.type = fn_decl @operator_Equal__carbon_thunk [concrete = constants.%operator_Equal__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%c.param: ref %Cell, %n.param: %i32) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %c.ref.loc13: ref %Cell = name_ref c, %c
// CHECK:STDOUT:   %int_42: Core.IntLiteral = int_value 42 [concrete = constants.%int_42.20e]
// CHECK:STDOUT:   %impl.elem0: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc13_7.1: <bound method> = bound_method %int_42, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_7.2: <bound method> = bound_method %int_42, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc13_7.2(%int_42) [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %.loc13_7.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %.loc13_7.2: %i32 = converted %int_42, %.loc13_7.1 [concrete = constants.%int_42.db5]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call.loc13: ref %Cell = call imports.%operator_Equal__carbon_thunk.decl(%c.ref.loc13, %.loc13_7.2)
// CHECK:STDOUT:   %c.ref.loc14: ref %Cell = name_ref c, %c
// CHECK:STDOUT:   %n.ref: %i32 = name_ref n, %n
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call.loc14: ref %Cell = call imports.%operator_Equal__carbon_thunk.decl(%c.ref.loc14, %n.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- copy_and_move.carbon = $copy_and_move
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %const: type = const_type %C [concrete]
// CHECK:STDOUT:   %ptr.0d3: type = ptr_type %const [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type.9c11d0.1: type = fn_type @operator_Equal__carbon_thunk.1 [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.1cf7eb.1: %operator_Equal__carbon_thunk.type.9c11d0.1 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.0a2: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.type: type = cpp_overload_set_type @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.value: %C.Make.cpp_overload_set.type = cpp_overload_set_value @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk.type: type = fn_type @Make__carbon_thunk [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk: %Make__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type.9c11d0.2: type = fn_type @operator_Equal__carbon_thunk.2 [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.1cf7eb.2: %operator_Equal__carbon_thunk.type.9c11d0.2 = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .C = %C.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.decl: type = class_decl @C [concrete = constants.%C] {} {}
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl.e10cd4.1: %operator_Equal__carbon_thunk.type.9c11d0.1 = fn_decl @operator_Equal__carbon_thunk.1 [concrete = constants.%operator_Equal__carbon_thunk.1cf7eb.1] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C.Make.cpp_overload_set.value: %C.Make.cpp_overload_set.type = cpp_overload_set_value @C.Make.cpp_overload_set [concrete = constants.%C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   %Make__carbon_thunk.decl: %Make__carbon_thunk.type = fn_decl @Make__carbon_thunk [concrete = constants.%Make__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl.e10cd4.2: %operator_Equal__carbon_thunk.type.9c11d0.2 = fn_decl @operator_Equal__carbon_thunk.2 [concrete = constants.%operator_Equal__carbon_thunk.1cf7eb.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%a.param: ref %C, %value.param: %C, %variable.param: ref %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref.loc19: ref %C = name_ref a, %a
// CHECK:STDOUT:   %value.ref: %C = name_ref value, %value
// CHECK:STDOUT:   %.loc19_7: ref %C = value_as_ref %value.ref
// CHECK:STDOUT:   %addr.loc19: %ptr.0a2 = addr_of %.loc19_7
// CHECK:STDOUT:   %.loc19_5.1: %ptr.0d3 = as_compatible %addr.loc19
// CHECK:STDOUT:   %.loc19_5.2: %ptr.0d3 = converted %addr.loc19, %.loc19_5.1
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call.loc19: ref %C = call imports.%operator_Equal__carbon_thunk.decl.e10cd4.1(%a.ref.loc19, %.loc19_5.2)
// CHECK:STDOUT:   %a.ref.loc20: ref %C = name_ref a, %a
// CHECK:STDOUT:   %variable.ref: ref %C = name_ref variable, %variable
// CHECK:STDOUT:   %.loc20_7.1: %C = acquire_value %variable.ref
// CHECK:STDOUT:   %.loc20_7.2: ref %C = value_as_ref %.loc20_7.1
// CHECK:STDOUT:   %addr.loc20: %ptr.0a2 = addr_of %.loc20_7.2
// CHECK:STDOUT:   %.loc20_5.1: %ptr.0d3 = as_compatible %addr.loc20
// CHECK:STDOUT:   %.loc20_5.2: %ptr.0d3 = converted %addr.loc20, %.loc20_5.1
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call.loc20: ref %C = call imports.%operator_Equal__carbon_thunk.decl.e10cd4.1(%a.ref.loc20, %.loc20_5.2)
// CHECK:STDOUT:   %a.ref.loc21: ref %C = name_ref a, %a
// CHECK:STDOUT:   %Cpp.ref.loc21: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %C.ref.loc21: type = name_ref C, imports.%C.decl [concrete = constants.%C]
// CHECK:STDOUT:   %Make.ref: %C.Make.cpp_overload_set.type = name_ref Make, imports.%C.Make.cpp_overload_set.value [concrete = constants.%C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %addr.loc21_18: %ptr.0a2 = addr_of %_.var
// CHECK:STDOUT:   %Make__carbon_thunk.call: init %empty_tuple.type = call imports.%Make__carbon_thunk.decl(%addr.loc21_18)
// CHECK:STDOUT:   %.loc21: init %C to %_.var = mark_in_place_init %Make__carbon_thunk.call
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %addr.loc21_5: %ptr.0a2 = addr_of %_.var
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call.loc21: ref %C = call imports.%operator_Equal__carbon_thunk.decl.e10cd4.2(%a.ref.loc21, %addr.loc21_5)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- implicit.carbon = $implicit
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %P: type = class_type @P [concrete]
// CHECK:STDOUT:   %const: type = const_type %P [concrete]
// CHECK:STDOUT:   %ptr.437: type = ptr_type %const [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type: type = fn_type @operator_Equal__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk: %operator_Equal__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.e3e: type = ptr_type %P [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl: %operator_Equal__carbon_thunk.type = fn_decl @operator_Equal__carbon_thunk [concrete = constants.%operator_Equal__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%a.param: ref %P, %b.param: %P) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref: ref %P = name_ref a, %a
// CHECK:STDOUT:   %b.ref: %P = name_ref b, %b
// CHECK:STDOUT:   %.loc14_7: ref %P = value_as_ref %b.ref
// CHECK:STDOUT:   %addr: %ptr.e3e = addr_of %.loc14_7
// CHECK:STDOUT:   %.loc14_5.1: %ptr.437 = as_compatible %addr
// CHECK:STDOUT:   %.loc14_5.2: %ptr.437 = converted %addr, %.loc14_5.1
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call: ref %P = call imports.%operator_Equal__carbon_thunk.decl(%a.ref, %.loc14_5.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- member_of_union.carbon = $member_of_union
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %U.316: type = class_type @U [concrete]
// CHECK:STDOUT:   %Trivial: type = class_type @Trivial [concrete]
// CHECK:STDOUT:   %NonTrivial: type = class_type @NonTrivial [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %U.elem.d70: type = unbound_element_type %U.316, %Trivial [concrete]
// CHECK:STDOUT:   %U.elem.ba1: type = unbound_element_type %U.316, %NonTrivial [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %Int.d4bbe0.1: type = class_type @Int, @Int(%N) [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %U.elem.ac3: type = unbound_element_type %U.316, %i32 [concrete]
// CHECK:STDOUT:   %const.f26: type = const_type %Trivial [concrete]
// CHECK:STDOUT:   %ptr.af2: type = ptr_type %const.f26 [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type.9c11d0.1: type = fn_type @operator_Equal__carbon_thunk.1 [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.1cf7eb.1: %operator_Equal__carbon_thunk.type.9c11d0.1 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.0ff: type = ptr_type %Trivial [concrete]
// CHECK:STDOUT:   %const.b38: type = const_type %NonTrivial [concrete]
// CHECK:STDOUT:   %ptr.d7a: type = ptr_type %const.b38 [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type.9c11d0.2: type = fn_type @operator_Equal__carbon_thunk.2 [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.1cf7eb.2: %operator_Equal__carbon_thunk.type.9c11d0.2 = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.94d: type = ptr_type %NonTrivial [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %AssignWith.type.93f: type = facet_type <@AssignWith, @AssignWith(Core.IntLiteral)> [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.81c7d0.1: type = facet_type <@ImplicitAs, @ImplicitAs(%Int.d4bbe0.1)> [symbolic]
// CHECK:STDOUT:   %U.f16: %ImplicitAs.type.81c7d0.1 = symbolic_binding U, 1 [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.fc5cf0.1: type = fn_type @Int.as.AssignWith.impl.Op.2, @Int.as.AssignWith.impl.43c(%N, %U.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.00da66.1: %Int.as.AssignWith.impl.Op.type.fc5cf0.1 = struct_value () [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.fc5cf0.2: type = fn_type @Int.as.AssignWith.impl.Op.3, @Int.as.AssignWith.impl.43c(%N, %U.f16) [symbolic]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.00da66.2: %Int.as.AssignWith.impl.Op.type.fc5cf0.2 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.33a: <witness> = impl_witness imports.%AssignWith.impl_witness_table.f64, @Int.as.AssignWith.impl.43c(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %AssignWith.facet.142: %AssignWith.type.93f = facet_value %i32, (%AssignWith.impl_witness.33a) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.392: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(Core.IntLiteral, %AssignWith.facet.142) [concrete]
// CHECK:STDOUT:   %.31f: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.392, %AssignWith.facet.142 [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.ad718b.1: type = fn_type @Int.as.AssignWith.impl.Op.3, @Int.as.AssignWith.impl.43c(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.c18a2a.1: %Int.as.AssignWith.impl.Op.type.ad718b.1 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.type.ad718b.2: type = fn_type @Int.as.AssignWith.impl.Op.2, @Int.as.AssignWith.impl.43c(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.c18a2a.2: %Int.as.AssignWith.impl.Op.type.ad718b.2 = struct_value () [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.c0dc1a.1: <specific function> = specific_function %Int.as.AssignWith.impl.Op.c18a2a.2, @Int.as.AssignWith.impl.Op.2(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn.c0dc1a.2: <specific function> = specific_function %Int.as.AssignWith.impl.Op.c18a2a.1, @Int.as.AssignWith.impl.Op.3(%int_32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl.e10cd4.1: %operator_Equal__carbon_thunk.type.9c11d0.1 = fn_decl @operator_Equal__carbon_thunk.1 [concrete = constants.%operator_Equal__carbon_thunk.1cf7eb.1] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl.e10cd4.2: %operator_Equal__carbon_thunk.type.9c11d0.2 = fn_decl @operator_Equal__carbon_thunk.2 [concrete = constants.%operator_Equal__carbon_thunk.1cf7eb.2] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.b28: @Int.as.AssignWith.impl.43c.%Int.as.AssignWith.impl.Op.type.2 (%Int.as.AssignWith.impl.Op.type.fc5cf0.1) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.43c.%Int.as.AssignWith.impl.Op.2 (constants.%Int.as.AssignWith.impl.Op.00da66.1)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.f64 = impl_witness_table (%Core.import_ref.b28), @Int.as.AssignWith.impl.43c [concrete]
// CHECK:STDOUT:   %Core.Op.e1d: @Int.as.AssignWith.impl.43c.%Int.as.AssignWith.impl.Op.type.1 (%Int.as.AssignWith.impl.Op.type.fc5cf0.2) = import_ref Core//prelude/types/int, Op, loaded [symbolic = @Int.as.AssignWith.impl.43c.%Int.as.AssignWith.impl.Op.1 (constants.%Int.as.AssignWith.impl.Op.00da66.2)]
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%u.param: ref %U.316, %t.param: %Trivial, %s.param: %NonTrivial) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %u.ref.loc24: ref %U.316 = name_ref u, %u
// CHECK:STDOUT:   %t.ref.loc24_4: %U.elem.d70 = name_ref t, @U.%field_decl.1 [concrete = @U.%field_decl.1]
// CHECK:STDOUT:   %.loc24_4: ref %Trivial = class_element_access %u.ref.loc24, element0
// CHECK:STDOUT:   %t.ref.loc24_9: %Trivial = name_ref t, %t
// CHECK:STDOUT:   %.loc24_9: ref %Trivial = value_as_ref %t.ref.loc24_9
// CHECK:STDOUT:   %addr.loc24: %ptr.0ff = addr_of %.loc24_9
// CHECK:STDOUT:   %.loc24_7.1: %ptr.af2 = as_compatible %addr.loc24
// CHECK:STDOUT:   %.loc24_7.2: %ptr.af2 = converted %addr.loc24, %.loc24_7.1
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call.loc24: ref %Trivial = call imports.%operator_Equal__carbon_thunk.decl.e10cd4.1(%.loc24_4, %.loc24_7.2)
// CHECK:STDOUT:   %u.ref.loc25: ref %U.316 = name_ref u, %u
// CHECK:STDOUT:   %s.ref.loc25_4: %U.elem.ba1 = name_ref s, @U.%field_decl.2 [concrete = @U.%field_decl.2]
// CHECK:STDOUT:   %.loc25_4: ref %NonTrivial = class_element_access %u.ref.loc25, element1
// CHECK:STDOUT:   %s.ref.loc25_9: %NonTrivial = name_ref s, %s
// CHECK:STDOUT:   %.loc25_9: ref %NonTrivial = value_as_ref %s.ref.loc25_9
// CHECK:STDOUT:   %addr.loc25: %ptr.94d = addr_of %.loc25_9
// CHECK:STDOUT:   %.loc25_7.1: %ptr.d7a = as_compatible %addr.loc25
// CHECK:STDOUT:   %.loc25_7.2: %ptr.d7a = converted %addr.loc25, %.loc25_7.1
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call.loc25: ref %NonTrivial = call imports.%operator_Equal__carbon_thunk.decl.e10cd4.2(%.loc25_4, %.loc25_7.2)
// CHECK:STDOUT:   %u.ref.loc26: ref %U.316 = name_ref u, %u
// CHECK:STDOUT:   %i.ref: %U.elem.ac3 = name_ref i, @U.%field_decl.3 [concrete = @U.%field_decl.3]
// CHECK:STDOUT:   %.loc26_4: ref %i32 = class_element_access %u.ref.loc26, element2
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %impl.elem0.loc26_7: %.31f = impl_witness_access constants.%AssignWith.impl_witness.33a, element0 [concrete = constants.%Int.as.AssignWith.impl.Op.c18a2a.2]
// CHECK:STDOUT:   %bound_method.loc26_7.1: <bound method> = bound_method %.loc26_4, %impl.elem0.loc26_7
// CHECK:STDOUT:   %specific_fn.loc26_7: <specific function> = specific_function %impl.elem0.loc26_7, @Int.as.AssignWith.impl.Op.2(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.c0dc1a.1]
// CHECK:STDOUT:   %bound_method.loc26_7.2: <bound method> = bound_method %.loc26_4, %specific_fn.loc26_7
// CHECK:STDOUT:   %.loc26_7: %Int.as.AssignWith.impl.Op.type.ad718b.1 = specific_constant imports.%Core.Op.e1d, @Int.as.AssignWith.impl.43c(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.AssignWith.impl.Op.c18a2a.1]
// CHECK:STDOUT:   %Op.ref: %Int.as.AssignWith.impl.Op.type.ad718b.1 = name_ref Op, %.loc26_7 [concrete = constants.%Int.as.AssignWith.impl.Op.c18a2a.1]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.bound: <bound method> = bound_method %.loc26_4, %Op.ref
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.specific_fn: <specific function> = specific_function %Op.ref, @Int.as.AssignWith.impl.Op.3(constants.%int_32, constants.%ImplicitAs.facet) [concrete = constants.%Int.as.AssignWith.impl.Op.specific_fn.c0dc1a.2]
// CHECK:STDOUT:   %bound_method.loc26_7.3: <bound method> = bound_method %.loc26_4, %Int.as.AssignWith.impl.Op.specific_fn
// CHECK:STDOUT:   %impl.elem0.loc26_9: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc26_9.1: <bound method> = bound_method %int_1, %impl.elem0.loc26_9 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn.loc26_9: <specific function> = specific_function %impl.elem0.loc26_9, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc26_9.2: <bound method> = bound_method %int_1, %specific_fn.loc26_9 [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc26_9.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc26_9.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc26_9.2: %i32 = converted %int_1, %.loc26_9.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %Int.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.loc26_7.3(%.loc26_4, %.loc26_9.2)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- carbon_impl_where_cpp_has_no_candidate.carbon = $carbon_impl_where_cpp_has_no_candidate
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %N.531: type = class_type @N [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %AssignWith.type.019: type = facet_type <@AssignWith, @AssignWith(bool)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.33e: <witness> = impl_witness @N.as.AssignWith.impl.df5.%AssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %N.as.AssignWith.impl.Op.type.66daca.1: type = fn_type @N.as.AssignWith.impl.Op.loc11 [concrete]
// CHECK:STDOUT:   %N.as.AssignWith.impl.Op.980f8e.1: %N.as.AssignWith.impl.Op.type.66daca.1 = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.facet.d0d: %AssignWith.type.019 = facet_value %N.531, (%AssignWith.impl_witness.33e) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.a8f: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(bool, %AssignWith.facet.d0d) [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.35f: type = tuple_type (%i32, %i32) [concrete]
// CHECK:STDOUT:   %AssignWith.type.d5c: type = facet_type <@AssignWith, @AssignWith(%tuple.type.35f)> [concrete]
// CHECK:STDOUT:   %AssignWith.impl_witness.117: <witness> = impl_witness @N.as.AssignWith.impl.083.%AssignWith.impl_witness_table [concrete]
// CHECK:STDOUT:   %N.as.AssignWith.impl.Op.type.66daca.2: type = fn_type @N.as.AssignWith.impl.Op.loc15 [concrete]
// CHECK:STDOUT:   %N.as.AssignWith.impl.Op.980f8e.2: %N.as.AssignWith.impl.Op.type.66daca.2 = struct_value () [concrete]
// CHECK:STDOUT:   %AssignWith.facet.337: %AssignWith.type.d5c = facet_value %N.531, (%AssignWith.impl_witness.117) [concrete]
// CHECK:STDOUT:   %AssignWith.WithSelf.Op.type.648: type = fn_type @AssignWith.WithSelf.Op, @AssignWith.WithSelf(%tuple.type.35f, %AssignWith.facet.337) [concrete]
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete]
// CHECK:STDOUT:   %.bc9: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.a8f, %AssignWith.facet.d0d [concrete]
// CHECK:STDOUT:   %.61c: type = fn_type_with_self_type %AssignWith.WithSelf.Op.type.648, %AssignWith.facet.337 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%a.param: ref %N.531, %t.param: %tuple.type.35f) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %a.ref.loc24: ref %N.531 = name_ref a, %a
// CHECK:STDOUT:   %true: bool = bool_literal true [concrete = constants.%true]
// CHECK:STDOUT:   %impl.elem0.loc24: %.bc9 = impl_witness_access constants.%AssignWith.impl_witness.33e, element0 [concrete = constants.%N.as.AssignWith.impl.Op.980f8e.1]
// CHECK:STDOUT:   %bound_method.loc24: <bound method> = bound_method %a.ref.loc24, %impl.elem0.loc24
// CHECK:STDOUT:   %N.as.AssignWith.impl.Op.call.loc24: init %empty_tuple.type = call %bound_method.loc24(%a.ref.loc24, %true)
// CHECK:STDOUT:   %a.ref.loc25: ref %N.531 = name_ref a, %a
// CHECK:STDOUT:   %t.ref: %tuple.type.35f = name_ref t, %t
// CHECK:STDOUT:   %impl.elem0.loc25: %.61c = impl_witness_access constants.%AssignWith.impl_witness.117, element0 [concrete = constants.%N.as.AssignWith.impl.Op.980f8e.2]
// CHECK:STDOUT:   %bound_method.loc25: <bound method> = bound_method %a.ref.loc25, %impl.elem0.loc25
// CHECK:STDOUT:   %N.as.AssignWith.impl.Op.call.loc25: init %empty_tuple.type = call %bound_method.loc25(%a.ref.loc25, %t.ref)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- empty_struct_literal.carbon = $empty_struct_literal
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Empty: type = class_type @Empty [concrete]
// CHECK:STDOUT:   %empty_struct_type: type = struct_type {} [concrete]
// CHECK:STDOUT:   %empty_struct: %empty_struct_type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.f35: type = ptr_type %Empty [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type: type = fn_type @operator_Equal__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk: %operator_Equal__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %Empty.val: %Empty = struct_value () [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl: %operator_Equal__carbon_thunk.type = fn_decl @operator_Equal__carbon_thunk [concrete = constants.%operator_Equal__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%e.param: ref %Empty) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %e.ref: ref %Empty = name_ref e, %e
// CHECK:STDOUT:   %.loc10_8.1: %empty_struct_type = struct_literal () [concrete = constants.%empty_struct]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc10_8.2: init %Empty to %_.var = class_init () [concrete = constants.%Empty.val]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %addr: %ptr.f35 = addr_of %_.var
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call: ref %Empty = call imports.%operator_Equal__carbon_thunk.decl(%e.ref, %addr)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- tuple_literal.carbon = $tuple_literal
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Pt: type = class_type @Pt [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %tuple.type.f94: type = tuple_type (Core.IntLiteral, Core.IntLiteral) [concrete]
// CHECK:STDOUT:   %tuple: %tuple.type.f94 = tuple_value (%int_1.5b8, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %const.a49: type = const_type %Pt [concrete]
// CHECK:STDOUT:   %ptr.11c: type = ptr_type %const.a49 [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type: type = fn_type @operator_Equal__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk: %operator_Equal__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %ptr.bf0: type = ptr_type %Pt [concrete]
// CHECK:STDOUT:   %Pt__carbon_thunk.type: type = fn_type @Pt__carbon_thunk [concrete]
// CHECK:STDOUT:   %Pt__carbon_thunk: %Pt__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.3bd: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8a6: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.a55: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %Destroy.type: type = facet_type <@Destroy> [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.type: type = facet_type <@SubobjectDestroy> [concrete]
// CHECK:STDOUT:   %T.09f: %SubobjectDestroy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.type.dea: type = fn_type @T.as_type.as.DestroyImpl.impl.Op, @T.as_type.as.DestroyImpl.impl(%T.09f) [symbolic]
// CHECK:STDOUT:   %T.as_type.as.DestroyImpl.impl.Op.6e5: %T.as_type.as.DestroyImpl.impl.Op.type.dea = struct_value () [symbolic]
// CHECK:STDOUT:   %Pt.cpp_destructor.type: type = fn_type @Pt.cpp_destructor [concrete]
// CHECK:STDOUT:   %Pt.cpp_destructor: %Pt.cpp_destructor.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.fe1: <witness> = custom_witness (%Pt.cpp_destructor), @SubobjectDestroy [concrete]
// CHECK:STDOUT:   %SubobjectDestroy.facet.eaa: %SubobjectDestroy.type = facet_value %Pt, (%custom_witness.fe1) [concrete]
// CHECK:STDOUT:   %DestroyImpl.impl_witness.72d: <witness> = impl_witness imports.%DestroyImpl.impl_witness_table, @T.as_type.as.DestroyImpl.impl(%SubobjectDestroy.facet.eaa) [concrete]
// CHECK:STDOUT:   %Destroy.facet: %Destroy.type = facet_value %Pt, (%DestroyImpl.impl_witness.72d, %custom_witness.fe1) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl: %operator_Equal__carbon_thunk.type = fn_decl @operator_Equal__carbon_thunk [concrete = constants.%operator_Equal__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Pt__carbon_thunk.decl: %Pt__carbon_thunk.type = fn_decl @Pt__carbon_thunk [concrete = constants.%Pt__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT:   %Core.import_ref.74d: @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op.type (%T.as_type.as.DestroyImpl.impl.Op.type.dea) = import_ref Core//prelude/destroy, loc{{\d+_\d+}}, loaded [symbolic = @T.as_type.as.DestroyImpl.impl.%T.as_type.as.DestroyImpl.impl.Op (constants.%T.as_type.as.DestroyImpl.impl.Op.6e5)]
// CHECK:STDOUT:   %DestroyImpl.impl_witness_table = impl_witness_table (%Core.import_ref.74d), @T.as_type.as.DestroyImpl.impl [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%p.param: ref %Pt) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: ref %Pt = name_ref p, %p
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc13_12.1: %tuple.type.f94 = tuple_literal (%int_1, %int_2) [concrete = constants.%tuple]
// CHECK:STDOUT:   %.loc13_12.2: ref %Pt = temporary_storage
// CHECK:STDOUT:   %impl.elem0.loc13_8: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc13_8.1: <bound method> = bound_method %int_1, %impl.elem0.loc13_8 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282]
// CHECK:STDOUT:   %specific_fn.loc13_8: <specific function> = specific_function %impl.elem0.loc13_8, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_8.2: <bound method> = bound_method %int_1, %specific_fn.loc13_8 [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_8: init %i32 = call %bound_method.loc13_8.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc13_8.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_8 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc13_8.2: %i32 = converted %int_1, %.loc13_8.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %impl.elem0.loc13_11: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc13_11.1: <bound method> = bound_method %int_2, %impl.elem0.loc13_11 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8a6]
// CHECK:STDOUT:   %specific_fn.loc13_11: <specific function> = specific_function %impl.elem0.loc13_11, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_11.2: <bound method> = bound_method %int_2, %specific_fn.loc13_11 [concrete = constants.%bound_method.a55]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_11: init %i32 = call %bound_method.loc13_11.2(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc13_11.1: %i32 = value_of_initializer %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc13_11 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc13_11.2: %i32 = converted %int_2, %.loc13_11.1 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %addr.loc13_12: %ptr.bf0 = addr_of %.loc13_12.2
// CHECK:STDOUT:   %Pt__carbon_thunk.call: init %empty_tuple.type = call imports.%Pt__carbon_thunk.decl(%.loc13_8.2, %.loc13_11.2, %addr.loc13_12)
// CHECK:STDOUT:   %.loc13_12.3: init %Pt to %.loc13_12.2 = mark_in_place_init %Pt__carbon_thunk.call
// CHECK:STDOUT:   %.loc13_12.4: init %Pt = converted %.loc13_12.1, %.loc13_12.3
// CHECK:STDOUT:   %.loc13_12.5: ref %Pt = temporary %.loc13_12.2, %.loc13_12.4
// CHECK:STDOUT:   %.loc13_12.6: %Pt = acquire_value %.loc13_12.5
// CHECK:STDOUT:   %.loc13_12.7: ref %Pt = value_as_ref %.loc13_12.6
// CHECK:STDOUT:   %addr.loc13_5: %ptr.bf0 = addr_of %.loc13_12.7
// CHECK:STDOUT:   %.loc13_5.1: %ptr.11c = as_compatible %addr.loc13_5
// CHECK:STDOUT:   %.loc13_5.2: %ptr.11c = converted %addr.loc13_5, %.loc13_5.1
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call: ref %Pt = call imports.%operator_Equal__carbon_thunk.decl(%p.ref, %.loc13_5.2)
// CHECK:STDOUT:   %Destroy.facet.loc13_12.1: %Destroy.type = facet_value constants.%Pt, (constants.%DestroyImpl.impl_witness.72d, constants.%custom_witness.fe1) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc13_12.8: %Destroy.type = converted constants.%Pt, %Destroy.facet.loc13_12.1 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %Destroy.facet.loc13_12.2: %Destroy.type = facet_value constants.%Pt, (constants.%DestroyImpl.impl_witness.72d, constants.%custom_witness.fe1) [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   %.loc13_12.9: %Destroy.type = converted constants.%Pt, %Destroy.facet.loc13_12.2 [concrete = constants.%Destroy.facet]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %SelfDestruct.call: init %empty_tuple.type = call %SelfDestruct.specific_fn(%.loc13_12.5)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- struct_literal_to_union.carbon = $struct_literal_to_union
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %IntOrFloat: type = class_type @IntOrFloat [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %struct_type.a: type = struct_type {.a: Core.IntLiteral} [concrete]
// CHECK:STDOUT:   %struct: %struct_type.a = struct_value (%int_1.5b8) [concrete]
// CHECK:STDOUT:   %ptr.8dd: type = ptr_type %IntOrFloat [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type: type = fn_type @operator_Equal__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk: %operator_Equal__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl: %operator_Equal__carbon_thunk.type = fn_decl @operator_Equal__carbon_thunk [concrete = constants.%operator_Equal__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%u.param: ref %IntOrFloat) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %u.ref: ref %IntOrFloat = name_ref u, %u
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc13_14.1: %struct_type.a = struct_literal (%int_1) [concrete = constants.%struct]
// CHECK:STDOUT:   %impl.elem0: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc13_14.1: <bound method> = bound_method %int_1, %impl.elem0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc13_14.2: <bound method> = bound_method %int_1, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc13_14.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc13_14.2: init %i32 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc13_14.3: ref %i32 = class_element_access %_.var, element0
// CHECK:STDOUT:   %.loc13_14.4: init %i32 to %.loc13_14.3 = in_place_init %.loc13_14.2 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc13_14.5: init %IntOrFloat to %_.var = class_init (%.loc13_14.4)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %addr: %ptr.8dd = addr_of %_.var
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call: ref %IntOrFloat = call imports.%operator_Equal__carbon_thunk.decl(%u.ref, %addr)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- enum_is_assigned_directly.carbon = $enum_is_assigned_directly
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %E: type = class_type @E [concrete]
// CHECK:STDOUT:   %int_1: %E = int_value 1 [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.7f5: type = fn_type @Copy.WithSelf.Op.2 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.416: %Copy.WithSelf.Op.type.7f5 = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.bab: <witness> = custom_witness (%Copy.WithSelf.Op.416), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.d00: %Copy.type = facet_value %E, (%custom_witness.bab) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.60f: type = fn_type @Copy.WithSelf.Op.1, @Copy.WithSelf(%Copy.facet.d00) [concrete]
// CHECK:STDOUT:   %.320: type = fn_type_with_self_type %Copy.WithSelf.Op.type.60f, %Copy.facet.d00 [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.bound: <bound method> = bound_method %int_1, %Copy.WithSelf.Op.416 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .E = %E.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %E.decl: type = class_decl @E [concrete = constants.%E] {} {}
// CHECK:STDOUT:   %int_1: %E = int_value 1 [concrete = constants.%int_1]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%e.param: ref %E) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %e.ref: ref %E = name_ref e, %e
// CHECK:STDOUT:   %Cpp.ref.loc10: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:   %E.ref.loc10: type = name_ref E, imports.%E.decl [concrete = constants.%E]
// CHECK:STDOUT:   %b.ref: %E = name_ref b, imports.%int_1 [concrete = constants.%int_1]
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0: %.320 = impl_witness_access constants.%custom_witness.bab, element0 [concrete = constants.%Copy.WithSelf.Op.416]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %b.ref, %impl.elem0 [concrete = constants.%Copy.WithSelf.Op.bound]
// CHECK:STDOUT:   %Copy.WithSelf.Op.call: init %E = call %bound_method(%b.ref) [concrete = constants.%int_1]
// CHECK:STDOUT:   assign %e.ref, %Copy.WithSelf.Op.call
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- todo_symbolic_right_operand_is_assigned_directly.carbon = $todo_symbolic_right_operand_is_assigned_directly
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.62e: type = facet_type <@ImplicitAs, @ImplicitAs(%C)> [concrete]
// CHECK:STDOUT:   %pattern_type.c0f: type = pattern_type %ImplicitAs.type.62e [concrete]
// CHECK:STDOUT:   %T.patt.393: %pattern_type.c0f = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.be9: %ImplicitAs.type.62e = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type.0a7: type = facet_access_type %T.be9 [symbolic]
// CHECK:STDOUT:   %pattern_type.791: type = pattern_type %T.as_type.0a7 [symbolic]
// CHECK:STDOUT:   %t.param_patt: %pattern_type.791 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %t.patt: %pattern_type.791 = wrapper_binding_pattern t, %t.param_patt [symbolic]
// CHECK:STDOUT:   %ImplicitAs.lookup_impl_witness.ee4: <witness> = lookup_impl_witness %T.be9, @ImplicitAs, @ImplicitAs(%C) [symbolic]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.2ba: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%C, %T.be9) [symbolic]
// CHECK:STDOUT:   %.8f7: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.2ba, %T.be9 [symbolic]
// CHECK:STDOUT:   %impl.elem0.42b: %.8f7 = impl_witness_access %ImplicitAs.lookup_impl_witness.ee4, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.adb: <specific function> = specific_impl_function %impl.elem0.42b, @ImplicitAs.WithSelf.Convert(%C, %T.be9) [symbolic]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @F(%T.loc14_7.2: %ImplicitAs.type.62e) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(constants.%C, %T.loc14_7.1) [symbolic = %ImplicitAs.WithSelf.Convert.type (constants.%ImplicitAs.WithSelf.Convert.type.2ba)]
// CHECK:STDOUT:   %.loc16_5.2: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type, %T.loc14_7.1 [symbolic = %.loc16_5.2 (constants.%.8f7)]
// CHECK:STDOUT:   %ImplicitAs.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc14_7.1, @ImplicitAs, @ImplicitAs(constants.%C) [symbolic = %ImplicitAs.lookup_impl_witness (constants.%ImplicitAs.lookup_impl_witness.ee4)]
// CHECK:STDOUT:   %impl.elem0.loc16_5.2: @F.%.loc16_5.2 (%.8f7) = impl_witness_access %ImplicitAs.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc16_5.2 (constants.%impl.elem0.42b)]
// CHECK:STDOUT:   %specific_impl_fn.loc16_5.2: <specific function> = specific_impl_function %impl.elem0.loc16_5.2, @ImplicitAs.WithSelf.Convert(constants.%C, %T.loc14_7.1) [symbolic = %specific_impl_fn.loc16_5.2 (constants.%specific_impl_fn.adb)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%c.param: ref %C, %t.param: @F.%T.as_type.loc14_50.1 (%T.as_type.0a7)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %c.ref: ref %C = name_ref c, %c
// CHECK:STDOUT:     %t.ref: @F.%T.as_type.loc14_50.1 (%T.as_type.0a7) = name_ref t, %t
// CHECK:STDOUT:     %impl.elem0.loc16_5.1: @F.%.loc16_5.2 (%.8f7) = impl_witness_access constants.%ImplicitAs.lookup_impl_witness.ee4, element0 [symbolic = %impl.elem0.loc16_5.2 (constants.%impl.elem0.42b)]
// CHECK:STDOUT:     %bound_method.loc16_5.1: <bound method> = bound_method %t.ref, %impl.elem0.loc16_5.1
// CHECK:STDOUT:     %specific_impl_fn.loc16_5.1: <specific function> = specific_impl_function %impl.elem0.loc16_5.1, @ImplicitAs.WithSelf.Convert(constants.%C, constants.%T.be9) [symbolic = %specific_impl_fn.loc16_5.2 (constants.%specific_impl_fn.adb)]
// CHECK:STDOUT:     %bound_method.loc16_5.2: <bound method> = bound_method %t.ref, %specific_impl_fn.loc16_5.1
// CHECK:STDOUT:     %.loc16_3: ref %C = splice_block %c.ref {}
// CHECK:STDOUT:     %ImplicitAs.WithSelf.Convert.call: init %C to %.loc16_3 = call %bound_method.loc16_5.2(%t.ref)
// CHECK:STDOUT:     %.loc16_5.1: init %C = converted %t.ref, %ImplicitAs.WithSelf.Convert.call
// CHECK:STDOUT:     assign %c.ref, %.loc16_5.1
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @F(constants.%T.be9) {
// CHECK:STDOUT:   %T.patt.loc14_7.2 => constants.%T.patt.393
// CHECK:STDOUT:   %T.loc14_7.1 => constants.%T.be9
// CHECK:STDOUT:   %T.as_type.loc14_50.1 => constants.%T.as_type.0a7
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.791
// CHECK:STDOUT:   %t.param_patt.loc14_48.2 => constants.%t.param_patt
// CHECK:STDOUT:   %t.patt.loc14_48.2 => constants.%t.patt
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- todo_generic_type_parameter_is_assigned_directly.carbon = $todo_generic_type_parameter_is_assigned_directly
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %pattern_type.e81: type = pattern_type %Copy.type [concrete]
// CHECK:STDOUT:   %T.patt.fe6: %pattern_type.e81 = symbolic_binding_pattern T, 0 [symbolic]
// CHECK:STDOUT:   %T.f84: %Copy.type = symbolic_binding T, 0 [symbolic]
// CHECK:STDOUT:   %T.as_type: type = facet_access_type %T.f84 [symbolic]
// CHECK:STDOUT:   %pattern_type.2c66b4.2: type = pattern_type %T.as_type [symbolic]
// CHECK:STDOUT:   %dst.param_patt.4e7: %pattern_type.2c66b4.2 = ref_param_pattern [symbolic]
// CHECK:STDOUT:   %dst.patt.2e6: %pattern_type.2c66b4.2 = wrapper_binding_pattern dst, %dst.param_patt.4e7 [symbolic]
// CHECK:STDOUT:   %src.param_patt.317: %pattern_type.2c66b4.2 = value_param_pattern [symbolic]
// CHECK:STDOUT:   %src.patt.9fd: %pattern_type.2c66b4.2 = wrapper_binding_pattern src, %src.param_patt.317 [symbolic]
// CHECK:STDOUT:   %Copy.lookup_impl_witness.d9c: <witness> = lookup_impl_witness %T.f84, @Copy [symbolic]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.d2f9c3.2: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%T.f84) [symbolic]
// CHECK:STDOUT:   %.8bf: type = fn_type_with_self_type %Copy.WithSelf.Op.type.d2f9c3.2, %T.f84 [symbolic]
// CHECK:STDOUT:   %impl.elem0.bb5: %.8bf = impl_witness_access %Copy.lookup_impl_witness.d9c, element0 [symbolic]
// CHECK:STDOUT:   %specific_impl_fn.2ac: <specific function> = specific_impl_function %impl.elem0.bb5, @Copy.WithSelf.Op(%T.f84) [symbolic]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.bbc: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.265: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %.265 [concrete]
// CHECK:STDOUT:   %C.Op.type: type = fn_type @C.Op [concrete]
// CHECK:STDOUT:   %C.Op: %C.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d0d: <witness> = custom_witness (%C.Op), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.ab1: %Copy.type = facet_value %C, (%custom_witness.d0d) [concrete]
// CHECK:STDOUT:   %dst.param_patt.30f: %pattern_type.bbc = ref_param_pattern [concrete]
// CHECK:STDOUT:   %dst.patt.801: %pattern_type.bbc = wrapper_binding_pattern dst, %dst.param_patt.30f [concrete]
// CHECK:STDOUT:   %src.param_patt.cbe: %pattern_type.bbc = value_param_pattern [concrete]
// CHECK:STDOUT:   %src.patt.8a8: %pattern_type.bbc = wrapper_binding_pattern src, %src.param_patt.cbe [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.e90: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.ab1) [concrete]
// CHECK:STDOUT:   %.677: type = fn_type_with_self_type %Copy.WithSelf.Op.type.e90, %Copy.facet.ab1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @CopyInto(%T.loc15_14.2: %Copy.type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %Copy.WithSelf.Op.type: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%T.loc15_14.1) [symbolic = %Copy.WithSelf.Op.type (constants.%Copy.WithSelf.Op.type.d2f9c3.2)]
// CHECK:STDOUT:   %.loc17_9.3: type = fn_type_with_self_type %Copy.WithSelf.Op.type, %T.loc15_14.1 [symbolic = %.loc17_9.3 (constants.%.8bf)]
// CHECK:STDOUT:   %Copy.lookup_impl_witness: <witness> = lookup_impl_witness %T.loc15_14.1, @Copy [symbolic = %Copy.lookup_impl_witness (constants.%Copy.lookup_impl_witness.d9c)]
// CHECK:STDOUT:   %impl.elem0.loc17_9.2: @CopyInto.%.loc17_9.3 (%.8bf) = impl_witness_access %Copy.lookup_impl_witness, element0 [symbolic = %impl.elem0.loc17_9.2 (constants.%impl.elem0.bb5)]
// CHECK:STDOUT:   %specific_impl_fn.loc17_9.2: <specific function> = specific_impl_function %impl.elem0.loc17_9.2, @Copy.WithSelf.Op(%T.loc15_14.1) [symbolic = %specific_impl_fn.loc17_9.2 (constants.%specific_impl_fn.2ac)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%dst.param: ref @CopyInto.%T.as_type.loc15_36.1 (%T.as_type), %src.param: @CopyInto.%T.as_type.loc15_36.1 (%T.as_type)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %dst.ref: ref @CopyInto.%T.as_type.loc15_36.1 (%T.as_type) = name_ref dst, %dst
// CHECK:STDOUT:     %src.ref: @CopyInto.%T.as_type.loc15_36.1 (%T.as_type) = name_ref src, %src
// CHECK:STDOUT:     %impl.elem0.loc17_9.1: @CopyInto.%.loc17_9.3 (%.8bf) = impl_witness_access constants.%Copy.lookup_impl_witness.d9c, element0 [symbolic = %impl.elem0.loc17_9.2 (constants.%impl.elem0.bb5)]
// CHECK:STDOUT:     %bound_method.loc17_9.1: <bound method> = bound_method %src.ref, %impl.elem0.loc17_9.1
// CHECK:STDOUT:     %.loc17_9.1: %Copy.type = converted constants.%T.as_type, constants.%T.f84 [symbolic = %T.loc15_14.1 (constants.%T.f84)]
// CHECK:STDOUT:     %.loc17_9.2: %Copy.type = converted constants.%T.as_type, constants.%T.f84 [symbolic = %T.loc15_14.1 (constants.%T.f84)]
// CHECK:STDOUT:     %specific_impl_fn.loc17_9.1: <specific function> = specific_impl_function %impl.elem0.loc17_9.1, @Copy.WithSelf.Op(constants.%T.f84) [symbolic = %specific_impl_fn.loc17_9.2 (constants.%specific_impl_fn.2ac)]
// CHECK:STDOUT:     %bound_method.loc17_9.2: <bound method> = bound_method %src.ref, %specific_impl_fn.loc17_9.1
// CHECK:STDOUT:     %.loc17_3: ref @CopyInto.%T.as_type.loc15_36.1 (%T.as_type) = splice_block %dst.ref {}
// CHECK:STDOUT:     %Copy.WithSelf.Op.call: init @CopyInto.%T.as_type.loc15_36.1 (%T.as_type) to %.loc17_3 = call %bound_method.loc17_9.2(%src.ref)
// CHECK:STDOUT:     assign %dst.ref, %Copy.WithSelf.Op.call
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @CopyInto(constants.%T.f84) {
// CHECK:STDOUT:   %T.patt.loc15_14.2 => constants.%T.patt.fe6
// CHECK:STDOUT:   %T.loc15_14.1 => constants.%T.f84
// CHECK:STDOUT:   %T.as_type.loc15_36.1 => constants.%T.as_type
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.2c66b4.2
// CHECK:STDOUT:   %dst.param_patt.loc15_34.2 => constants.%dst.param_patt.4e7
// CHECK:STDOUT:   %dst.patt.loc15_34.2 => constants.%dst.patt.2e6
// CHECK:STDOUT:   %src.param_patt.loc15_42.2 => constants.%src.param_patt.317
// CHECK:STDOUT:   %src.patt.loc15_42.2 => constants.%src.patt.9fd
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @CopyInto(constants.%Copy.facet.ab1) {
// CHECK:STDOUT:   %T.patt.loc15_14.2 => constants.%T.patt.fe6
// CHECK:STDOUT:   %T.loc15_14.1 => constants.%Copy.facet.ab1
// CHECK:STDOUT:   %T.as_type.loc15_36.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.bbc
// CHECK:STDOUT:   %dst.param_patt.loc15_34.2 => constants.%dst.param_patt.30f
// CHECK:STDOUT:   %dst.patt.loc15_34.2 => constants.%dst.patt.801
// CHECK:STDOUT:   %src.param_patt.loc15_42.2 => constants.%src.param_patt.cbe
// CHECK:STDOUT:   %src.patt.loc15_42.2 => constants.%src.patt.8a8
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete => constants.%complete_type
// CHECK:STDOUT:   %Copy.WithSelf.Op.type => constants.%Copy.WithSelf.Op.type.e90
// CHECK:STDOUT:   %.loc17_9.3 => constants.%.677
// CHECK:STDOUT:   %Copy.lookup_impl_witness => constants.%custom_witness.d0d
// CHECK:STDOUT:   %impl.elem0.loc17_9.2 => constants.%C.Op
// CHECK:STDOUT:   %specific_impl_fn.loc17_9.2 => constants.%C.Op
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- template_dependent_calls_operator.carbon = $template_dependent_calls_operator
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.9a5: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d: type = pattern_type %T [template]
// CHECK:STDOUT:   %dst.param_patt.2ba: %pattern_type.51d = ref_param_pattern [template]
// CHECK:STDOUT:   %dst.patt.7e5: %pattern_type.51d = wrapper_binding_pattern dst, %dst.param_patt.2ba [template]
// CHECK:STDOUT:   %src.param_patt.b14: %pattern_type.51d = value_param_pattern [template]
// CHECK:STDOUT:   %src.patt.e98: %pattern_type.51d = wrapper_binding_pattern src, %src.param_patt.b14 [template]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (<instruction>) [concrete]
// CHECK:STDOUT:   %.1db: type = type_of_inst @AssignTemplate.%tuple.elem0 [template]
// CHECK:STDOUT:   %.f42: %.1db = splice_inst @AssignTemplate.%tuple.elem0 [template]
// CHECK:STDOUT:   %require_complete.2fe: <witness> = require_complete_type %.1db [template]
// CHECK:STDOUT:   %.9b7: %.1db = splice_inst @AssignTemplate.%.loc16_7.8 [template]
// CHECK:STDOUT:   %.8e7: %empty_tuple.type = splice_inst @AssignTemplate.%.loc16_7.10 [template]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.bbc: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.265: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %.265 [concrete]
// CHECK:STDOUT:   %dst.param_patt.30f: %pattern_type.bbc = ref_param_pattern [concrete]
// CHECK:STDOUT:   %dst.patt.801: %pattern_type.bbc = wrapper_binding_pattern dst, %dst.param_patt.30f [concrete]
// CHECK:STDOUT:   %src.param_patt.cbe: %pattern_type.bbc = value_param_pattern [concrete]
// CHECK:STDOUT:   %src.patt.8a8: %pattern_type.bbc = wrapper_binding_pattern src, %src.param_patt.cbe [concrete]
// CHECK:STDOUT:   %const: type = const_type %C [concrete]
// CHECK:STDOUT:   %ptr.0d3: type = ptr_type %const [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type: type = fn_type @operator_Equal__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk: %operator_Equal__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.0a2: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.350: ref %C = splice_block %operator_Equal__carbon_thunk.call {
// CHECK:STDOUT:       %.305: %C = specific_inst @AssignTemplate.%src.ref, @AssignTemplate(%C)
// CHECK:STDOUT:       %.05d: ref %C = specific_inst @AssignTemplate.%dst.ref, @AssignTemplate(%C)
// CHECK:STDOUT:       %.83c: ref %C = value_as_ref %.305
// CHECK:STDOUT:       %addr: %ptr.0a2 = addr_of %.83c
// CHECK:STDOUT:       %.0e0: %ptr.0d3 = as_compatible %addr
// CHECK:STDOUT:       %.460: %ptr.0d3 = converted %addr, %.0e0
// CHECK:STDOUT:       %operator_Equal__carbon_thunk.call: ref %C = call imports.%operator_Equal__carbon_thunk.decl(%.05d, %.460)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple: %tuple.type = tuple_value (%inst.splice_block.426619.1) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.fe7: ref %C = splice_block %.350 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl: %operator_Equal__carbon_thunk.type = fn_decl @operator_Equal__carbon_thunk [concrete = constants.%operator_Equal__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AssignTemplate(%T.loc14_29.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc16_7.5: %tuple.type = assign_action %dst.ref, %src.ref [template]
// CHECK:STDOUT:   %tuple.elem0: <instruction> = tuple_access %.loc16_7.5, element0 [template]
// CHECK:STDOUT:   %.loc16_7.6: type = type_of_inst %tuple.elem0 [template = %.loc16_7.6 (constants.%.1db)]
// CHECK:STDOUT:   %.loc16_7.7: @AssignTemplate.%.loc16_7.6 (%.1db) = splice_inst %tuple.elem0 [template = %.loc16_7.7 (constants.%.f42)]
// CHECK:STDOUT:   %require_complete.loc16: <witness> = require_complete_type %.loc16_7.6 [template = %require_complete.loc16 (constants.%require_complete.2fe)]
// CHECK:STDOUT:   %.loc16_7.8: <instruction> = convert_to_category_action %.loc16_7.2, element9 [template]
// CHECK:STDOUT:   %.loc16_7.9: @AssignTemplate.%.loc16_7.6 (%.1db) = splice_inst %.loc16_7.8 [template = %.loc16_7.9 (constants.%.9b7)]
// CHECK:STDOUT:   %.loc16_7.10: <instruction> = destroy_temporaries_action (%.loc16_7.8), invalid [template]
// CHECK:STDOUT:   %.loc16_7.11: %empty_tuple.type = splice_inst %.loc16_7.10 [template = %.loc16_7.11 (constants.%.8e7)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%dst.param: ref @AssignTemplate.%T.loc14_29.1 (%T), %src.param: @AssignTemplate.%T.loc14_29.1 (%T)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %dst.ref: ref @AssignTemplate.%T.loc14_29.1 (%T) = name_ref dst, %dst
// CHECK:STDOUT:     %src.ref: @AssignTemplate.%T.loc14_29.1 (%T) = name_ref src, %src
// CHECK:STDOUT:     %.loc16_7.1: type = type_of_inst %tuple.elem0 [template = %.loc16_7.6 (constants.%.1db)]
// CHECK:STDOUT:     %.loc16_7.2: @AssignTemplate.%.loc16_7.6 (%.1db) = splice_inst %tuple.elem0 [template = %.loc16_7.7 (constants.%.f42)]
// CHECK:STDOUT:     %.loc16_7.3: @AssignTemplate.%.loc16_7.6 (%.1db) = splice_inst %.loc16_7.8 [template = %.loc16_7.9 (constants.%.9b7)]
// CHECK:STDOUT:     %.loc16_7.4: %empty_tuple.type = splice_inst %.loc16_7.10 [template = %.loc16_7.11 (constants.%.8e7)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignTemplate(constants.%T) {
// CHECK:STDOUT:   %T.patt.loc14_29.2 => constants.%T.patt
// CHECK:STDOUT:   %T.loc14_29.1 => constants.%T
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d
// CHECK:STDOUT:   %dst.param_patt.loc14_44.2 => constants.%dst.param_patt.2ba
// CHECK:STDOUT:   %dst.patt.loc14_44.2 => constants.%dst.patt.7e5
// CHECK:STDOUT:   %src.param_patt.loc14_52.2 => constants.%src.param_patt.b14
// CHECK:STDOUT:   %src.patt.loc14_52.2 => constants.%src.patt.e98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignTemplate(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc14_29.2 => constants.%T.patt
// CHECK:STDOUT:   %T.loc14_29.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.bbc
// CHECK:STDOUT:   %dst.param_patt.loc14_44.2 => constants.%dst.param_patt.30f
// CHECK:STDOUT:   %dst.patt.loc14_44.2 => constants.%dst.patt.801
// CHECK:STDOUT:   %src.param_patt.loc14_52.2 => constants.%src.param_patt.cbe
// CHECK:STDOUT:   %src.patt.loc14_52.2 => constants.%src.patt.8a8
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc14 => constants.%complete_type
// CHECK:STDOUT:   %.loc16_7.5 => constants.%tuple
// CHECK:STDOUT:   %tuple.elem0 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc16_7.6 => constants.%C
// CHECK:STDOUT:   %.loc16_7.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc16 => constants.%complete_type
// CHECK:STDOUT:   %.loc16_7.8 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc16_7.9 => <not constant>
// CHECK:STDOUT:   %.loc16_7.10 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc16_7.11 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- template_right_operand_only.carbon = $template_right_operand_only
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.9a5: type = pattern_type type [concrete]
// CHECK:STDOUT:   %U.patt: %pattern_type.9a5 = symbolic_binding_pattern U, 0, template [template]
// CHECK:STDOUT:   %U: type = symbolic_binding U, 0, template [template]
// CHECK:STDOUT:   %Cell: type = class_type @Cell [concrete]
// CHECK:STDOUT:   %pattern_type.51d: type = pattern_type %U [template]
// CHECK:STDOUT:   %src.param_patt.b14: %pattern_type.51d = value_param_pattern [template]
// CHECK:STDOUT:   %src.patt.e98: %pattern_type.51d = wrapper_binding_pattern src, %src.param_patt.b14 [template]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %.7b3: type = custom_layout_type {size=4, align=4, .value@0: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.5f5: <witness> = complete_type_witness %.7b3 [concrete]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (<instruction>) [concrete]
// CHECK:STDOUT:   %.1db: type = type_of_inst @AssignFrom.%tuple.elem0 [template]
// CHECK:STDOUT:   %.f42: %.1db = splice_inst @AssignFrom.%tuple.elem0 [template]
// CHECK:STDOUT:   %require_complete.2fe: <witness> = require_complete_type %.1db [template]
// CHECK:STDOUT:   %.9b7: %.1db = splice_inst @AssignFrom.%.loc15_7.8 [template]
// CHECK:STDOUT:   %.8e7: %empty_tuple.type = splice_inst @AssignFrom.%.loc15_7.10 [template]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %src.param_patt.929: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %src.patt.b95: %pattern_type.d94 = wrapper_binding_pattern src, %src.param_patt.929 [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type: type = fn_type @operator_Equal__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk: %operator_Equal__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.7e9: ref %Cell = splice_block %operator_Equal__carbon_thunk.call {
// CHECK:STDOUT:       %.255: %i32 = specific_inst @AssignFrom.%src.ref, @AssignFrom(%i32)
// CHECK:STDOUT:       %operator_Equal__carbon_thunk.call: ref %Cell = call imports.%operator_Equal__carbon_thunk.decl(@AssignFrom.%dst.ref, %.255)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple: %tuple.type = tuple_value (%inst.splice_block.426619.1) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.b80: ref %Cell = splice_block %.7e9 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl: %operator_Equal__carbon_thunk.type = fn_decl @operator_Equal__carbon_thunk [concrete = constants.%operator_Equal__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AssignFrom(%U.loc13_25.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc15_7.5: %tuple.type = assign_action %dst.ref, %src.ref [template]
// CHECK:STDOUT:   %tuple.elem0: <instruction> = tuple_access %.loc15_7.5, element0 [template]
// CHECK:STDOUT:   %.loc15_7.6: type = type_of_inst %tuple.elem0 [template = %.loc15_7.6 (constants.%.1db)]
// CHECK:STDOUT:   %.loc15_7.7: @AssignFrom.%.loc15_7.6 (%.1db) = splice_inst %tuple.elem0 [template = %.loc15_7.7 (constants.%.f42)]
// CHECK:STDOUT:   %require_complete.loc15: <witness> = require_complete_type %.loc15_7.6 [template = %require_complete.loc15 (constants.%require_complete.2fe)]
// CHECK:STDOUT:   %.loc15_7.8: <instruction> = convert_to_category_action %.loc15_7.2, element9 [template]
// CHECK:STDOUT:   %.loc15_7.9: @AssignFrom.%.loc15_7.6 (%.1db) = splice_inst %.loc15_7.8 [template = %.loc15_7.9 (constants.%.9b7)]
// CHECK:STDOUT:   %.loc15_7.10: <instruction> = destroy_temporaries_action (%.loc15_7.8), invalid [template]
// CHECK:STDOUT:   %.loc15_7.11: %empty_tuple.type = splice_inst %.loc15_7.10 [template = %.loc15_7.11 (constants.%.8e7)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%dst.param: ref %Cell, %src.param: @AssignFrom.%U.loc13_25.1 (%U)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %dst.ref: ref %Cell = name_ref dst, %dst
// CHECK:STDOUT:     %src.ref: @AssignFrom.%U.loc13_25.1 (%U) = name_ref src, %src
// CHECK:STDOUT:     %.loc15_7.1: type = type_of_inst %tuple.elem0 [template = %.loc15_7.6 (constants.%.1db)]
// CHECK:STDOUT:     %.loc15_7.2: @AssignFrom.%.loc15_7.6 (%.1db) = splice_inst %tuple.elem0 [template = %.loc15_7.7 (constants.%.f42)]
// CHECK:STDOUT:     %.loc15_7.3: @AssignFrom.%.loc15_7.6 (%.1db) = splice_inst %.loc15_7.8 [template = %.loc15_7.9 (constants.%.9b7)]
// CHECK:STDOUT:     %.loc15_7.4: %empty_tuple.type = splice_inst %.loc15_7.10 [template = %.loc15_7.11 (constants.%.8e7)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignFrom(constants.%U) {
// CHECK:STDOUT:   %U.patt.loc13_25.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc13_25.1 => constants.%U
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d
// CHECK:STDOUT:   %src.param_patt.loc13_55.2 => constants.%src.param_patt.b14
// CHECK:STDOUT:   %src.patt.loc13_55.2 => constants.%src.patt.e98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignFrom(constants.%i32) {
// CHECK:STDOUT:   %U.patt.loc13_25.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc13_25.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %src.param_patt.loc13_55.2 => constants.%src.param_patt.929
// CHECK:STDOUT:   %src.patt.loc13_55.2 => constants.%src.patt.b95
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc13 => constants.%complete_type.f8a
// CHECK:STDOUT:   %.loc15_7.5 => constants.%tuple
// CHECK:STDOUT:   %tuple.elem0 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc15_7.6 => constants.%Cell
// CHECK:STDOUT:   %.loc15_7.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc15 => constants.%complete_type.5f5
// CHECK:STDOUT:   %.loc15_7.8 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc15_7.9 => <not constant>
// CHECK:STDOUT:   %.loc15_7.10 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc15_7.11 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- template_converting_operator.carbon = $template_converting_operator
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.9a5: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt: %pattern_type.9a5 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %U.patt: %pattern_type.9a5 = symbolic_binding_pattern U, 1, template [template]
// CHECK:STDOUT:   %U: type = symbolic_binding U, 1, template [template]
// CHECK:STDOUT:   %pattern_type.51d: type = pattern_type %T [template]
// CHECK:STDOUT:   %dst.param_patt.2ba: %pattern_type.51d = ref_param_pattern [template]
// CHECK:STDOUT:   %dst.patt.7e5: %pattern_type.51d = wrapper_binding_pattern dst, %dst.param_patt.2ba [template]
// CHECK:STDOUT:   %pattern_type.946: type = pattern_type %U [template]
// CHECK:STDOUT:   %src.param_patt.464: %pattern_type.946 = value_param_pattern [template]
// CHECK:STDOUT:   %src.patt.57c: %pattern_type.946 = wrapper_binding_pattern src, %src.param_patt.464 [template]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (<instruction>) [concrete]
// CHECK:STDOUT:   %.1db: type = type_of_inst @AssignFrom.%tuple.elem0 [template]
// CHECK:STDOUT:   %.f42: %.1db = splice_inst @AssignFrom.%tuple.elem0 [template]
// CHECK:STDOUT:   %require_complete.2fe: <witness> = require_complete_type %.1db [template]
// CHECK:STDOUT:   %.9b7: %.1db = splice_inst @AssignFrom.%.loc18_7.8 [template]
// CHECK:STDOUT:   %.8e7: %empty_tuple.type = splice_inst @AssignFrom.%.loc18_7.10 [template]
// CHECK:STDOUT:   %Target: type = class_type @Target [concrete]
// CHECK:STDOUT:   %pattern_type.2e9: type = pattern_type %Target [concrete]
// CHECK:STDOUT:   %Source: type = class_type @Source [concrete]
// CHECK:STDOUT:   %pattern_type.ae4: type = pattern_type %Source [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %.7b3e65.1: type = custom_layout_type {size=4, align=4, .value@0: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.5f5eb9.1: <witness> = complete_type_witness %.7b3e65.1 [concrete]
// CHECK:STDOUT:   %.7b3e65.2: type = custom_layout_type {size=4, align=4, .value@0: %i32} [concrete]
// CHECK:STDOUT:   %complete_type.5f5eb9.2: <witness> = complete_type_witness %.7b3e65.2 [concrete]
// CHECK:STDOUT:   %dst.param_patt.b36: %pattern_type.2e9 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %dst.patt.35c: %pattern_type.2e9 = wrapper_binding_pattern dst, %dst.param_patt.b36 [concrete]
// CHECK:STDOUT:   %src.param_patt.53d: %pattern_type.ae4 = value_param_pattern [concrete]
// CHECK:STDOUT:   %src.patt.219: %pattern_type.ae4 = wrapper_binding_pattern src, %src.param_patt.53d [concrete]
// CHECK:STDOUT:   %const: type = const_type %Source [concrete]
// CHECK:STDOUT:   %ptr.70f: type = ptr_type %const [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type: type = fn_type @operator_Equal__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk: %operator_Equal__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %ptr.5f6: type = ptr_type %Source [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.984: ref %Target = splice_block %operator_Equal__carbon_thunk.call {
// CHECK:STDOUT:       %.8fe: %Source = specific_inst @AssignFrom.%src.ref, @AssignFrom(%Target, %Source)
// CHECK:STDOUT:       %.8c1: ref %Target = specific_inst @AssignFrom.%dst.ref, @AssignFrom(%Target, %Source)
// CHECK:STDOUT:       %.f55: ref %Source = value_as_ref %.8fe
// CHECK:STDOUT:       %addr: %ptr.5f6 = addr_of %.f55
// CHECK:STDOUT:       %.d29: %ptr.70f = as_compatible %addr
// CHECK:STDOUT:       %.d97: %ptr.70f = converted %addr, %.d29
// CHECK:STDOUT:       %operator_Equal__carbon_thunk.call: ref %Target = call imports.%operator_Equal__carbon_thunk.decl(%.8c1, %.d97)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple: %tuple.type = tuple_value (%inst.splice_block.426619.1) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.07a: ref %Target = splice_block %.984 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl: %operator_Equal__carbon_thunk.type = fn_decl @operator_Equal__carbon_thunk [concrete = constants.%operator_Equal__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AssignFrom(%T.loc16_25.2: type, %U.loc16_43.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc18_7.5: %tuple.type = assign_action %dst.ref, %src.ref [template]
// CHECK:STDOUT:   %tuple.elem0: <instruction> = tuple_access %.loc18_7.5, element0 [template]
// CHECK:STDOUT:   %.loc18_7.6: type = type_of_inst %tuple.elem0 [template = %.loc18_7.6 (constants.%.1db)]
// CHECK:STDOUT:   %.loc18_7.7: @AssignFrom.%.loc18_7.6 (%.1db) = splice_inst %tuple.elem0 [template = %.loc18_7.7 (constants.%.f42)]
// CHECK:STDOUT:   %require_complete.loc18: <witness> = require_complete_type %.loc18_7.6 [template = %require_complete.loc18 (constants.%require_complete.2fe)]
// CHECK:STDOUT:   %.loc18_7.8: <instruction> = convert_to_category_action %.loc18_7.2, element9 [template]
// CHECK:STDOUT:   %.loc18_7.9: @AssignFrom.%.loc18_7.6 (%.1db) = splice_inst %.loc18_7.8 [template = %.loc18_7.9 (constants.%.9b7)]
// CHECK:STDOUT:   %.loc18_7.10: <instruction> = destroy_temporaries_action (%.loc18_7.8), invalid [template]
// CHECK:STDOUT:   %.loc18_7.11: %empty_tuple.type = splice_inst %.loc18_7.10 [template = %.loc18_7.11 (constants.%.8e7)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%dst.param: ref @AssignFrom.%T.loc16_25.1 (%T), %src.param: @AssignFrom.%U.loc16_43.1 (%U)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %dst.ref: ref @AssignFrom.%T.loc16_25.1 (%T) = name_ref dst, %dst
// CHECK:STDOUT:     %src.ref: @AssignFrom.%U.loc16_43.1 (%U) = name_ref src, %src
// CHECK:STDOUT:     %.loc18_7.1: type = type_of_inst %tuple.elem0 [template = %.loc18_7.6 (constants.%.1db)]
// CHECK:STDOUT:     %.loc18_7.2: @AssignFrom.%.loc18_7.6 (%.1db) = splice_inst %tuple.elem0 [template = %.loc18_7.7 (constants.%.f42)]
// CHECK:STDOUT:     %.loc18_7.3: @AssignFrom.%.loc18_7.6 (%.1db) = splice_inst %.loc18_7.8 [template = %.loc18_7.9 (constants.%.9b7)]
// CHECK:STDOUT:     %.loc18_7.4: %empty_tuple.type = splice_inst %.loc18_7.10 [template = %.loc18_7.11 (constants.%.8e7)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignFrom(constants.%T, constants.%U) {
// CHECK:STDOUT:   %T.patt.loc16_25.2 => constants.%T.patt
// CHECK:STDOUT:   %T.loc16_25.1 => constants.%T
// CHECK:STDOUT:   %U.patt.loc16_43.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc16_43.1 => constants.%U
// CHECK:STDOUT:   %pattern_type.loc16_58 => constants.%pattern_type.51d
// CHECK:STDOUT:   %dst.param_patt.loc16_58.2 => constants.%dst.param_patt.2ba
// CHECK:STDOUT:   %dst.patt.loc16_58.2 => constants.%dst.patt.7e5
// CHECK:STDOUT:   %pattern_type.loc16_66 => constants.%pattern_type.946
// CHECK:STDOUT:   %src.param_patt.loc16_66.2 => constants.%src.param_patt.464
// CHECK:STDOUT:   %src.patt.loc16_66.2 => constants.%src.patt.57c
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignFrom(constants.%Target, constants.%Source) {
// CHECK:STDOUT:   %T.patt.loc16_25.2 => constants.%T.patt
// CHECK:STDOUT:   %T.loc16_25.1 => constants.%Target
// CHECK:STDOUT:   %U.patt.loc16_43.2 => constants.%U.patt
// CHECK:STDOUT:   %U.loc16_43.1 => constants.%Source
// CHECK:STDOUT:   %pattern_type.loc16_58 => constants.%pattern_type.2e9
// CHECK:STDOUT:   %dst.param_patt.loc16_58.2 => constants.%dst.param_patt.b36
// CHECK:STDOUT:   %dst.patt.loc16_58.2 => constants.%dst.patt.35c
// CHECK:STDOUT:   %pattern_type.loc16_66 => constants.%pattern_type.ae4
// CHECK:STDOUT:   %src.param_patt.loc16_66.2 => constants.%src.param_patt.53d
// CHECK:STDOUT:   %src.patt.loc16_66.2 => constants.%src.patt.219
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc16_58 => constants.%complete_type.5f5eb9.1
// CHECK:STDOUT:   %require_complete.loc16_66 => constants.%complete_type.5f5eb9.2
// CHECK:STDOUT:   %.loc18_7.5 => constants.%tuple
// CHECK:STDOUT:   %tuple.elem0 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc18_7.6 => constants.%Target
// CHECK:STDOUT:   %.loc18_7.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc18 => constants.%complete_type.5f5eb9.1
// CHECK:STDOUT:   %.loc18_7.8 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc18_7.9 => <not constant>
// CHECK:STDOUT:   %.loc18_7.10 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc18_7.11 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- template_temporary_right_operand_move_assigns.carbon = $template_temporary_right_operand_move_assigns
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.9a587c.1: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d: type = pattern_type %T.67d [template]
// CHECK:STDOUT:   %dst.param_patt.2ba: %pattern_type.51d = ref_param_pattern [template]
// CHECK:STDOUT:   %dst.patt.7e5: %pattern_type.51d = wrapper_binding_pattern dst, %dst.param_patt.2ba [template]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %.695: type = type_of_inst @AssignMade.%.loc19_10.3 [template]
// CHECK:STDOUT:   %.e6b: %.695 = splice_inst @AssignMade.%.loc19_10.3 [template]
// CHECK:STDOUT:   %.5e1: type = type_of_inst @AssignMade.%.loc19_16.3 [template]
// CHECK:STDOUT:   %.03f: %.5e1 = splice_inst @AssignMade.%.loc19_16.3 [template]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (<instruction>) [concrete]
// CHECK:STDOUT:   %.1db: type = type_of_inst @AssignMade.%tuple.elem0 [template]
// CHECK:STDOUT:   %.f42: %.1db = splice_inst @AssignMade.%tuple.elem0 [template]
// CHECK:STDOUT:   %require_complete.2fe: <witness> = require_complete_type %.1db [template]
// CHECK:STDOUT:   %.9b7: %.1db = splice_inst @AssignMade.%.loc19_7.8 [template]
// CHECK:STDOUT:   %.586: %empty_tuple.type = splice_inst @AssignMade.%.loc19_7.10 [template]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %pattern_type.bbc: type = pattern_type %C [concrete]
// CHECK:STDOUT:   %.265: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type: <witness> = complete_type_witness %.265 [concrete]
// CHECK:STDOUT:   %dst.param_patt.30f: %pattern_type.bbc = ref_param_pattern [concrete]
// CHECK:STDOUT:   %dst.patt.801: %pattern_type.bbc = wrapper_binding_pattern dst, %dst.param_patt.30f [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.type: type = cpp_overload_set_type @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %C.Make.cpp_overload_set.value: %C.Make.cpp_overload_set.type = cpp_overload_set_value @C.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %inst.name_ref: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %Make.ref: %C.Make.cpp_overload_set.type = name_ref Make, imports.%C.Make.cpp_overload_set.value [concrete = %C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %ptr.0a2: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk.type: type = fn_type @Make__carbon_thunk [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk: %Make__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.cb1: init %C = splice_block %.c14 {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %addr.e8e08c.2: %ptr.0a2 = addr_of %_.var
// CHECK:STDOUT:       %Make__carbon_thunk.call: init %empty_tuple.type = call imports.%Make__carbon_thunk.decl(%addr.e8e08c.2)
// CHECK:STDOUT:       %.c14: init %C to %_.var = mark_in_place_init %Make__carbon_thunk.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type: type = fn_type @operator_Equal__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk: %operator_Equal__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.5f6: ref %C = splice_block %operator_Equal__carbon_thunk.call {
// CHECK:STDOUT:       %.d84: ref %C = specific_inst @AssignMade.%dst.ref, @AssignMade(%C)
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %addr.e8e08c.1: %ptr.0a2 = addr_of %_.var
// CHECK:STDOUT:       %operator_Equal__carbon_thunk.call: ref %C = call imports.%operator_Equal__carbon_thunk.decl(%.d84, %addr.e8e08c.1)
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple: %tuple.type = tuple_value (%inst.splice_block.426619.2) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.6de: ref %C = splice_block %.5f6 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %C.Make.cpp_overload_set.value: %C.Make.cpp_overload_set.type = cpp_overload_set_value @C.Make.cpp_overload_set [concrete = constants.%C.Make.cpp_overload_set.value]
// CHECK:STDOUT:   %Make__carbon_thunk.decl: %Make__carbon_thunk.type = fn_decl @Make__carbon_thunk [concrete = constants.%Make__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl: %operator_Equal__carbon_thunk.type = fn_decl @operator_Equal__carbon_thunk [concrete = constants.%operator_Equal__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AssignMade(%T.loc17_25.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc19_10.3: <instruction> = access_member_action %T.ref.loc19, Make [template]
// CHECK:STDOUT:   %.loc19_10.4: type = type_of_inst %.loc19_10.3 [template = %.loc19_10.4 (constants.%.695)]
// CHECK:STDOUT:   %.loc19_10.5: @AssignMade.%.loc19_10.4 (%.695) = splice_inst %.loc19_10.3 [template = %.loc19_10.5 (constants.%.e6b)]
// CHECK:STDOUT:   %.loc19_16.3: <instruction> = call_action (%.loc19_10.2), false [template]
// CHECK:STDOUT:   %.loc19_16.4: type = type_of_inst %.loc19_16.3 [template = %.loc19_16.4 (constants.%.5e1)]
// CHECK:STDOUT:   %.loc19_16.5: @AssignMade.%.loc19_16.4 (%.5e1) = splice_inst %.loc19_16.3 [template = %.loc19_16.5 (constants.%.03f)]
// CHECK:STDOUT:   %.loc19_7.5: %tuple.type = assign_action %dst.ref, %.loc19_16.2 [template]
// CHECK:STDOUT:   %tuple.elem0: <instruction> = tuple_access %.loc19_7.5, element0 [template]
// CHECK:STDOUT:   %.loc19_7.6: type = type_of_inst %tuple.elem0 [template = %.loc19_7.6 (constants.%.1db)]
// CHECK:STDOUT:   %.loc19_7.7: @AssignMade.%.loc19_7.6 (%.1db) = splice_inst %tuple.elem0 [template = %.loc19_7.7 (constants.%.f42)]
// CHECK:STDOUT:   %require_complete.loc19: <witness> = require_complete_type %.loc19_7.6 [template = %require_complete.loc19 (constants.%require_complete.2fe)]
// CHECK:STDOUT:   %.loc19_7.8: <instruction> = convert_to_category_action %.loc19_7.2, element9 [template]
// CHECK:STDOUT:   %.loc19_7.9: @AssignMade.%.loc19_7.6 (%.1db) = splice_inst %.loc19_7.8 [template = %.loc19_7.9 (constants.%.9b7)]
// CHECK:STDOUT:   %.loc19_7.10: <instruction> = destroy_temporaries_action (%.loc19_7.8, %.loc19_16.3, %.loc19_10.3), invalid [template]
// CHECK:STDOUT:   %.loc19_7.11: %empty_tuple.type = splice_inst %.loc19_7.10 [template = %.loc19_7.11 (constants.%.586)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%dst.param: ref @AssignMade.%T.loc17_25.1 (%T.67d)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %dst.ref: ref @AssignMade.%T.loc17_25.1 (%T.67d) = name_ref dst, %dst
// CHECK:STDOUT:     %T.ref.loc19: type = name_ref T, %T.loc17_25.2 [template = %T.loc17_25.1 (constants.%T.67d)]
// CHECK:STDOUT:     %.loc19_10.1: type = type_of_inst %.loc19_10.3 [template = %.loc19_10.4 (constants.%.695)]
// CHECK:STDOUT:     %.loc19_10.2: @AssignMade.%.loc19_10.4 (%.695) = splice_inst %.loc19_10.3 [template = %.loc19_10.5 (constants.%.e6b)]
// CHECK:STDOUT:     %.loc19_16.1: type = type_of_inst %.loc19_16.3 [template = %.loc19_16.4 (constants.%.5e1)]
// CHECK:STDOUT:     %.loc19_16.2: @AssignMade.%.loc19_16.4 (%.5e1) = splice_inst %.loc19_16.3 [template = %.loc19_16.5 (constants.%.03f)]
// CHECK:STDOUT:     %.loc19_7.1: type = type_of_inst %tuple.elem0 [template = %.loc19_7.6 (constants.%.1db)]
// CHECK:STDOUT:     %.loc19_7.2: @AssignMade.%.loc19_7.6 (%.1db) = splice_inst %tuple.elem0 [template = %.loc19_7.7 (constants.%.f42)]
// CHECK:STDOUT:     %.loc19_7.3: @AssignMade.%.loc19_7.6 (%.1db) = splice_inst %.loc19_7.8 [template = %.loc19_7.9 (constants.%.9b7)]
// CHECK:STDOUT:     %.loc19_7.4: %empty_tuple.type = splice_inst %.loc19_7.10 [template = %.loc19_7.11 (constants.%.586)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignMade(constants.%T.67d) {
// CHECK:STDOUT:   %T.patt.loc17_25.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc17_25.1 => constants.%T.67d
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d
// CHECK:STDOUT:   %dst.param_patt.loc17_40.2 => constants.%dst.param_patt.2ba
// CHECK:STDOUT:   %dst.patt.loc17_40.2 => constants.%dst.patt.7e5
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignMade(constants.%C) {
// CHECK:STDOUT:   %T.patt.loc17_25.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc17_25.1 => constants.%C
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.bbc
// CHECK:STDOUT:   %dst.param_patt.loc17_40.2 => constants.%dst.param_patt.30f
// CHECK:STDOUT:   %dst.patt.loc17_40.2 => constants.%dst.patt.801
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc17 => constants.%complete_type
// CHECK:STDOUT:   %.loc19_10.3 => constants.%inst.name_ref
// CHECK:STDOUT:   %.loc19_10.4 => constants.%C.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc19_10.5 => constants.%C.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc19_16.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc19_16.4 => constants.%C
// CHECK:STDOUT:   %.loc19_16.5 => <not constant>
// CHECK:STDOUT:   %.loc19_7.5 => constants.%tuple
// CHECK:STDOUT:   %tuple.elem0 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc19_7.6 => constants.%C
// CHECK:STDOUT:   %.loc19_7.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc19 => constants.%complete_type
// CHECK:STDOUT:   %.loc19_7.8 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc19_7.9 => <not constant>
// CHECK:STDOUT:   %.loc19_7.10 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc19_7.11 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- template_by_value_operator.carbon = $template_by_value_operator
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Holder: type = class_type @Holder [concrete]
// CHECK:STDOUT:   %V: type = class_type @V [concrete]
// CHECK:STDOUT:   %.265: type = custom_layout_type {size=1, align=1} [concrete]
// CHECK:STDOUT:   %complete_type.d47: <witness> = complete_type_witness %.265 [concrete]
// CHECK:STDOUT:   %pattern_type.fdd: type = pattern_type %V [concrete]
// CHECK:STDOUT:   %Holder.elem: type = unbound_element_type %Holder, %V [concrete]
// CHECK:STDOUT:   %struct_type.v.c2b: type = struct_type {.v: %V} [concrete]
// CHECK:STDOUT:   %complete_type.0ec: <witness> = complete_type_witness %struct_type.v.c2b [concrete]
// CHECK:STDOUT:   %pattern_type.9a587c.1: type = pattern_type type [concrete]
// CHECK:STDOUT:   %T.patt.3a0592.1: %pattern_type.9a587c.1 = symbolic_binding_pattern T, 0, template [template]
// CHECK:STDOUT:   %T.67d: type = symbolic_binding T, 0, template [template]
// CHECK:STDOUT:   %pattern_type.51d: type = pattern_type %T.67d [template]
// CHECK:STDOUT:   %dst.param_patt.2ba: %pattern_type.51d = ref_param_pattern [template]
// CHECK:STDOUT:   %dst.patt.7e5: %pattern_type.51d = wrapper_binding_pattern dst, %dst.param_patt.2ba [template]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %.695: type = type_of_inst @AssignMade.%.loc23_10.3 [template]
// CHECK:STDOUT:   %.e6b: %.695 = splice_inst @AssignMade.%.loc23_10.3 [template]
// CHECK:STDOUT:   %.5e1: type = type_of_inst @AssignMade.%.loc23_16.3 [template]
// CHECK:STDOUT:   %.03f: %.5e1 = splice_inst @AssignMade.%.loc23_16.3 [template]
// CHECK:STDOUT:   %tuple.type.f7a: type = tuple_type (<instruction>) [concrete]
// CHECK:STDOUT:   %.1db: type = type_of_inst @AssignMade.%tuple.elem0 [template]
// CHECK:STDOUT:   %.f42: %.1db = splice_inst @AssignMade.%tuple.elem0 [template]
// CHECK:STDOUT:   %require_complete.2fe: <witness> = require_complete_type %.1db [template]
// CHECK:STDOUT:   %.9b7: %.1db = splice_inst @AssignMade.%.loc23_7.8 [template]
// CHECK:STDOUT:   %.586: %empty_tuple.type = splice_inst @AssignMade.%.loc23_7.10 [template]
// CHECK:STDOUT:   %t.param_patt.d4a: %pattern_type.51d = ref_param_pattern [template]
// CHECK:STDOUT:   %t.patt.e90: %pattern_type.51d = wrapper_binding_pattern t, %t.param_patt.d4a [template]
// CHECK:STDOUT:   %.fd0: type = type_of_inst @AssignMadeV.%.loc29_4.3 [template]
// CHECK:STDOUT:   %.040: %.fd0 = splice_inst @AssignMadeV.%.loc29_4.3 [template]
// CHECK:STDOUT:   %V.Make.cpp_overload_set.type: type = cpp_overload_set_type @V.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %V.Make.cpp_overload_set.value: %V.Make.cpp_overload_set.type = cpp_overload_set_value @V.Make.cpp_overload_set [concrete]
// CHECK:STDOUT:   %ptr.136: type = ptr_type %V [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk.type: type = fn_type @Make__carbon_thunk [concrete]
// CHECK:STDOUT:   %Make__carbon_thunk: %Make__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %tuple.type.413: type = tuple_type (<instruction>, <instruction>) [concrete]
// CHECK:STDOUT:   %.416: %V = splice_inst @AssignMadeV.%tuple.elem1 [template]
// CHECK:STDOUT:   %.5aa: type = type_of_inst @AssignMadeV.%tuple.elem0 [template]
// CHECK:STDOUT:   %.e0d: %.5aa = splice_inst @AssignMadeV.%tuple.elem0 [template]
// CHECK:STDOUT:   %require_complete.13c: <witness> = require_complete_type %.5aa [template]
// CHECK:STDOUT:   %.1a0: %.5aa = splice_inst @AssignMadeV.%.loc29_7.10 [template]
// CHECK:STDOUT:   %.b79: %empty_tuple.type = splice_inst @AssignMadeV.%.loc29_7.12 [template]
// CHECK:STDOUT:   %pattern_type.4e9: type = pattern_type %Holder [concrete]
// CHECK:STDOUT:   %dst.param_patt.d5a: %pattern_type.fdd = ref_param_pattern [concrete]
// CHECK:STDOUT:   %dst.patt.6af: %pattern_type.fdd = wrapper_binding_pattern dst, %dst.param_patt.d5a [concrete]
// CHECK:STDOUT:   %t.param_patt.76a: %pattern_type.4e9 = ref_param_pattern [concrete]
// CHECK:STDOUT:   %t.patt.f88: %pattern_type.4e9 = wrapper_binding_pattern t, %t.param_patt.76a [concrete]
// CHECK:STDOUT:   %inst.name_ref: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %Make.ref: %V.Make.cpp_overload_set.type = name_ref Make, imports.%V.Make.cpp_overload_set.value [concrete = %V.Make.cpp_overload_set.value]
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.be7: init %V = splice_block %.683 {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %addr.0da35e.3: %ptr.136 = addr_of %_.var.6e239d.2
// CHECK:STDOUT:       %Make__carbon_thunk.call: init %empty_tuple.type = call imports.%Make__carbon_thunk.decl(%addr.0da35e.3)
// CHECK:STDOUT:       %.683: init %V to %_.var.6e239d.2 = mark_in_place_init %Make__carbon_thunk.call
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.type: type = fn_type @operator_Equal__carbon_thunk [concrete]
// CHECK:STDOUT:   %operator_Equal__carbon_thunk: %operator_Equal__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.dc0: ref %V = splice_block %operator_Equal__carbon_thunk.call.a07 {
// CHECK:STDOUT:       %.cb3: ref %V = specific_inst @AssignMade.%dst.ref, @AssignMade(%V)
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %addr.0da35e.2: %ptr.136 = addr_of %_.var.6e239d.2
// CHECK:STDOUT:       %operator_Equal__carbon_thunk.call.a07: ref %V = call imports.%operator_Equal__carbon_thunk.decl(%.cb3, %addr.0da35e.2)
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple.242: %tuple.type.f7a = tuple_value (%inst.splice_block.426619.2) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.223: ref %V = splice_block %.dc0 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.4: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.1: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.5: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.4f8: ref %V = splice_block %.13a {
// CHECK:STDOUT:       %.a60: ref %Holder = specific_inst @AssignMadeV.%t.ref, @AssignMadeV(%Holder)
// CHECK:STDOUT:       %v.ref: %Holder.elem = name_ref v, @Holder.%field_decl [concrete = @Holder.%field_decl]
// CHECK:STDOUT:       %.13a: ref %V = class_element_access %.a60, element0
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.6: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.775: ref %V = splice_block %operator_Equal__carbon_thunk.call.70b {
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:       %addr.0da35e.1: %ptr.136 = addr_of %_.var.6e239d.1
// CHECK:STDOUT:       %operator_Equal__carbon_thunk.call.70b: ref %V = call imports.%operator_Equal__carbon_thunk.decl(%.4f8, %addr.0da35e.1)
// CHECK:STDOUT:       <elided>
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.var_storage: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %_.var.6e239d.1: ref %V = var_storage @V.cpp_operator.%_.param_patt
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple.37b: %tuple.type.413 = tuple_value (%inst.splice_block.426619.6, %inst.var_storage) [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.7: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ba6: ref %V = splice_block %.775 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %inst.splice_block.426619.8: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2b22.2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Cpp: <namespace> = namespace file.%Cpp.import_cpp, [concrete] {
// CHECK:STDOUT:     .V = %V.decl
// CHECK:STDOUT:     import Cpp//...
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %V.decl: type = class_decl @V [concrete = constants.%V] {} {}
// CHECK:STDOUT:   %V.Make.cpp_overload_set.value: %V.Make.cpp_overload_set.type = cpp_overload_set_value @V.Make.cpp_overload_set [concrete = constants.%V.Make.cpp_overload_set.value]
// CHECK:STDOUT:   %Make__carbon_thunk.decl: %Make__carbon_thunk.type = fn_decl @Make__carbon_thunk [concrete = constants.%Make__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.decl: %operator_Equal__carbon_thunk.type = fn_decl @operator_Equal__carbon_thunk [concrete = constants.%operator_Equal__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AssignMade(%T.loc21_25.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc23_10.3: <instruction> = access_member_action %T.ref.loc23, Make [template]
// CHECK:STDOUT:   %.loc23_10.4: type = type_of_inst %.loc23_10.3 [template = %.loc23_10.4 (constants.%.695)]
// CHECK:STDOUT:   %.loc23_10.5: @AssignMade.%.loc23_10.4 (%.695) = splice_inst %.loc23_10.3 [template = %.loc23_10.5 (constants.%.e6b)]
// CHECK:STDOUT:   %.loc23_16.3: <instruction> = call_action (%.loc23_10.2), false [template]
// CHECK:STDOUT:   %.loc23_16.4: type = type_of_inst %.loc23_16.3 [template = %.loc23_16.4 (constants.%.5e1)]
// CHECK:STDOUT:   %.loc23_16.5: @AssignMade.%.loc23_16.4 (%.5e1) = splice_inst %.loc23_16.3 [template = %.loc23_16.5 (constants.%.03f)]
// CHECK:STDOUT:   %.loc23_7.5: %tuple.type.f7a = assign_action %dst.ref, %.loc23_16.2 [template]
// CHECK:STDOUT:   %tuple.elem0: <instruction> = tuple_access %.loc23_7.5, element0 [template]
// CHECK:STDOUT:   %.loc23_7.6: type = type_of_inst %tuple.elem0 [template = %.loc23_7.6 (constants.%.1db)]
// CHECK:STDOUT:   %.loc23_7.7: @AssignMade.%.loc23_7.6 (%.1db) = splice_inst %tuple.elem0 [template = %.loc23_7.7 (constants.%.f42)]
// CHECK:STDOUT:   %require_complete.loc23: <witness> = require_complete_type %.loc23_7.6 [template = %require_complete.loc23 (constants.%require_complete.2fe)]
// CHECK:STDOUT:   %.loc23_7.8: <instruction> = convert_to_category_action %.loc23_7.2, element9 [template]
// CHECK:STDOUT:   %.loc23_7.9: @AssignMade.%.loc23_7.6 (%.1db) = splice_inst %.loc23_7.8 [template = %.loc23_7.9 (constants.%.9b7)]
// CHECK:STDOUT:   %.loc23_7.10: <instruction> = destroy_temporaries_action (%.loc23_7.8, %.loc23_16.3, %.loc23_10.3), invalid [template]
// CHECK:STDOUT:   %.loc23_7.11: %empty_tuple.type = splice_inst %.loc23_7.10 [template = %.loc23_7.11 (constants.%.586)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%dst.param: ref @AssignMade.%T.loc21_25.1 (%T.67d)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %dst.ref: ref @AssignMade.%T.loc21_25.1 (%T.67d) = name_ref dst, %dst
// CHECK:STDOUT:     %T.ref.loc23: type = name_ref T, %T.loc21_25.2 [template = %T.loc21_25.1 (constants.%T.67d)]
// CHECK:STDOUT:     %.loc23_10.1: type = type_of_inst %.loc23_10.3 [template = %.loc23_10.4 (constants.%.695)]
// CHECK:STDOUT:     %.loc23_10.2: @AssignMade.%.loc23_10.4 (%.695) = splice_inst %.loc23_10.3 [template = %.loc23_10.5 (constants.%.e6b)]
// CHECK:STDOUT:     %.loc23_16.1: type = type_of_inst %.loc23_16.3 [template = %.loc23_16.4 (constants.%.5e1)]
// CHECK:STDOUT:     %.loc23_16.2: @AssignMade.%.loc23_16.4 (%.5e1) = splice_inst %.loc23_16.3 [template = %.loc23_16.5 (constants.%.03f)]
// CHECK:STDOUT:     %.loc23_7.1: type = type_of_inst %tuple.elem0 [template = %.loc23_7.6 (constants.%.1db)]
// CHECK:STDOUT:     %.loc23_7.2: @AssignMade.%.loc23_7.6 (%.1db) = splice_inst %tuple.elem0 [template = %.loc23_7.7 (constants.%.f42)]
// CHECK:STDOUT:     %.loc23_7.3: @AssignMade.%.loc23_7.6 (%.1db) = splice_inst %.loc23_7.8 [template = %.loc23_7.9 (constants.%.9b7)]
// CHECK:STDOUT:     %.loc23_7.4: %empty_tuple.type = splice_inst %.loc23_7.10 [template = %.loc23_7.11 (constants.%.586)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AssignMadeV(%T.loc27_26.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc29_4.3: <instruction> = access_member_action %t.ref, v [template]
// CHECK:STDOUT:   %.loc29_4.4: type = type_of_inst %.loc29_4.3 [template = %.loc29_4.4 (constants.%.fd0)]
// CHECK:STDOUT:   %.loc29_4.5: @AssignMadeV.%.loc29_4.4 (%.fd0) = splice_inst %.loc29_4.3 [template = %.loc29_4.5 (constants.%.040)]
// CHECK:STDOUT:   %.loc29_7.6: %tuple.type.413 = assign_action %.loc29_4.2, %.loc29_20 [template]
// CHECK:STDOUT:   %tuple.elem0: <instruction> = tuple_access %.loc29_7.6, element0 [template]
// CHECK:STDOUT:   %tuple.elem1: <instruction> = tuple_access %.loc29_7.6, element1 [template]
// CHECK:STDOUT:   %.loc29_7.7: %V = splice_inst %tuple.elem1 [template = %.loc29_7.7 (constants.%.416)]
// CHECK:STDOUT:   %.loc29_7.8: type = type_of_inst %tuple.elem0 [template = %.loc29_7.8 (constants.%.5aa)]
// CHECK:STDOUT:   %.loc29_7.9: @AssignMadeV.%.loc29_7.8 (%.5aa) = splice_inst %tuple.elem0 [template = %.loc29_7.9 (constants.%.e0d)]
// CHECK:STDOUT:   %require_complete.loc29: <witness> = require_complete_type %.loc29_7.8 [template = %require_complete.loc29 (constants.%require_complete.13c)]
// CHECK:STDOUT:   %.loc29_7.10: <instruction> = convert_to_category_action %.loc29_7.3, element9 [template]
// CHECK:STDOUT:   %.loc29_7.11: @AssignMadeV.%.loc29_7.8 (%.5aa) = splice_inst %.loc29_7.10 [template = %.loc29_7.11 (constants.%.1a0)]
// CHECK:STDOUT:   %.loc29_7.12: <instruction> = destroy_temporaries_action (%.loc29_7.10, %.loc29_4.3), invalid [template]
// CHECK:STDOUT:   %.loc29_7.13: %empty_tuple.type = splice_inst %.loc29_7.12 [template = %.loc29_7.13 (constants.%.b79)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%t.param: ref @AssignMadeV.%T.loc27_26.1 (%T.67d)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %t.ref: ref @AssignMadeV.%T.loc27_26.1 (%T.67d) = name_ref t, %t
// CHECK:STDOUT:     %.loc29_4.1: type = type_of_inst %.loc29_4.3 [template = %.loc29_4.4 (constants.%.fd0)]
// CHECK:STDOUT:     %.loc29_4.2: @AssignMadeV.%.loc29_4.4 (%.fd0) = splice_inst %.loc29_4.3 [template = %.loc29_4.5 (constants.%.040)]
// CHECK:STDOUT:     %Cpp.ref: <namespace> = name_ref Cpp, imports.%Cpp [concrete = imports.%Cpp]
// CHECK:STDOUT:     %V.ref: type = name_ref V, imports.%V.decl [concrete = constants.%V]
// CHECK:STDOUT:     %Make.ref: %V.Make.cpp_overload_set.type = name_ref Make, imports.%V.Make.cpp_overload_set.value [concrete = constants.%V.Make.cpp_overload_set.value]
// CHECK:STDOUT:     %.loc29_7.1: %V = splice_inst %tuple.elem1 [template = %.loc29_7.7 (constants.%.416)]
// CHECK:STDOUT:     %addr: %ptr.136 = addr_of %.loc29_7.1
// CHECK:STDOUT:     %Make__carbon_thunk.call: init %empty_tuple.type = call imports.%Make__carbon_thunk.decl(%addr)
// CHECK:STDOUT:     %.loc29_20: init %V to %.loc29_7.1 = mark_in_place_init %Make__carbon_thunk.call
// CHECK:STDOUT:     %.loc29_7.2: type = type_of_inst %tuple.elem0 [template = %.loc29_7.8 (constants.%.5aa)]
// CHECK:STDOUT:     %.loc29_7.3: @AssignMadeV.%.loc29_7.8 (%.5aa) = splice_inst %tuple.elem0 [template = %.loc29_7.9 (constants.%.e0d)]
// CHECK:STDOUT:     %.loc29_7.4: @AssignMadeV.%.loc29_7.8 (%.5aa) = splice_inst %.loc29_7.10 [template = %.loc29_7.11 (constants.%.1a0)]
// CHECK:STDOUT:     %.loc29_7.5: %empty_tuple.type = splice_inst %.loc29_7.12 [template = %.loc29_7.13 (constants.%.b79)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignMade(constants.%T.67d) {
// CHECK:STDOUT:   %T.patt.loc21_25.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc21_25.1 => constants.%T.67d
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d
// CHECK:STDOUT:   %dst.param_patt.loc21_40.2 => constants.%dst.param_patt.2ba
// CHECK:STDOUT:   %dst.patt.loc21_40.2 => constants.%dst.patt.7e5
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignMadeV(constants.%T.67d) {
// CHECK:STDOUT:   %T.patt.loc27_26.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc27_26.1 => constants.%T.67d
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d
// CHECK:STDOUT:   %t.param_patt.loc27_39.2 => constants.%t.param_patt.d4a
// CHECK:STDOUT:   %t.patt.loc27_39.2 => constants.%t.patt.e90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignMade(constants.%V) {
// CHECK:STDOUT:   %T.patt.loc21_25.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc21_25.1 => constants.%V
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.fdd
// CHECK:STDOUT:   %dst.param_patt.loc21_40.2 => constants.%dst.param_patt.d5a
// CHECK:STDOUT:   %dst.patt.loc21_40.2 => constants.%dst.patt.6af
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc21 => constants.%complete_type.d47
// CHECK:STDOUT:   %.loc23_10.3 => constants.%inst.name_ref
// CHECK:STDOUT:   %.loc23_10.4 => constants.%V.Make.cpp_overload_set.type
// CHECK:STDOUT:   %.loc23_10.5 => constants.%V.Make.cpp_overload_set.value
// CHECK:STDOUT:   %.loc23_16.3 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc23_16.4 => constants.%V
// CHECK:STDOUT:   %.loc23_16.5 => <not constant>
// CHECK:STDOUT:   %.loc23_7.5 => constants.%tuple.242
// CHECK:STDOUT:   %tuple.elem0 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc23_7.6 => constants.%V
// CHECK:STDOUT:   %.loc23_7.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc23 => constants.%complete_type.d47
// CHECK:STDOUT:   %.loc23_7.8 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc23_7.9 => <not constant>
// CHECK:STDOUT:   %.loc23_7.10 => constants.%inst.splice_block.426619.4
// CHECK:STDOUT:   %.loc23_7.11 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignMadeV(constants.%Holder) {
// CHECK:STDOUT:   %T.patt.loc27_26.2 => constants.%T.patt.3a0592.1
// CHECK:STDOUT:   %T.loc27_26.1 => constants.%Holder
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.4e9
// CHECK:STDOUT:   %t.param_patt.loc27_39.2 => constants.%t.param_patt.76a
// CHECK:STDOUT:   %t.patt.loc27_39.2 => constants.%t.patt.f88
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc27 => constants.%complete_type.0ec
// CHECK:STDOUT:   %.loc29_4.3 => constants.%inst.splice_block.426619.5
// CHECK:STDOUT:   %.loc29_4.4 => constants.%V
// CHECK:STDOUT:   %.loc29_4.5 => <not constant>
// CHECK:STDOUT:   %.loc29_7.6 => constants.%tuple.37b
// CHECK:STDOUT:   %tuple.elem0 => constants.%inst.splice_block.426619.6
// CHECK:STDOUT:   %tuple.elem1 => constants.%inst.var_storage
// CHECK:STDOUT:   %.loc29_7.7 => <not constant>
// CHECK:STDOUT:   %.loc29_7.8 => constants.%V
// CHECK:STDOUT:   %.loc29_7.9 => <not constant>
// CHECK:STDOUT:   %require_complete.loc29 => constants.%complete_type.d47
// CHECK:STDOUT:   %.loc29_7.10 => constants.%inst.splice_block.426619.7
// CHECK:STDOUT:   %.loc29_7.11 => <not constant>
// CHECK:STDOUT:   %.loc29_7.12 => constants.%inst.splice_block.426619.8
// CHECK:STDOUT:   %.loc29_7.13 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- template_builtin_left_operand.carbon = $template_builtin_left_operand
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %pattern_type.9a5: type = pattern_type type [concrete]
// CHECK:STDOUT:   %U.patt.3a0: %pattern_type.9a5 = symbolic_binding_pattern U, 0, template [template]
// CHECK:STDOUT:   %U.67d: type = symbolic_binding U, 0, template [template]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %N: Core.IntLiteral = symbolic_binding N, 0 [symbolic]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %pattern_type.d94: type = pattern_type %i32 [concrete]
// CHECK:STDOUT:   %pattern_type.51d1c4.1: type = pattern_type %U.67d [template]
// CHECK:STDOUT:   %x.param_patt.91d: %pattern_type.51d1c4.1 = value_param_pattern [template]
// CHECK:STDOUT:   %x.patt.260: %pattern_type.51d1c4.1 = wrapper_binding_pattern x, %x.param_patt.91d [template]
// CHECK:STDOUT:   %i32.builtin: type = int_type signed, %int_32 [concrete]
// CHECK:STDOUT:   %complete_type.f8a: <witness> = complete_type_witness %i32.builtin [concrete]
// CHECK:STDOUT:   %tuple.type: type = tuple_type (<instruction>) [concrete]
// CHECK:STDOUT:   %.1db: type = type_of_inst @AssignInt.%tuple.elem0 [template]
// CHECK:STDOUT:   %.f42: %.1db = splice_inst @AssignInt.%tuple.elem0 [template]
// CHECK:STDOUT:   %require_complete.2fe: <witness> = require_complete_type %.1db [template]
// CHECK:STDOUT:   %.9b7: %.1db = splice_inst @AssignInt.%.loc9_5.8 [template]
// CHECK:STDOUT:   %.8e7: %empty_tuple.type = splice_inst @AssignInt.%.loc9_5.10 [template]
// CHECK:STDOUT:   %x.param_patt.051: %pattern_type.d94 = value_param_pattern [concrete]
// CHECK:STDOUT:   %x.patt.0f7: %pattern_type.d94 = wrapper_binding_pattern x, %x.param_patt.051 [concrete]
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
// CHECK:STDOUT:   %inst.splice_block.426619.1: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.f75: init %empty_tuple.type = splice_block %Int.as.AssignWith.impl.Op.call {
// CHECK:STDOUT:       %.b65: %i32 = specific_inst @AssignInt.%x.ref, @AssignInt(%i32)
// CHECK:STDOUT:       %impl.elem0.76f: %.529 = impl_witness_access %AssignWith.impl_witness.422, element0 [concrete = %Int.as.AssignWith.impl.Op.573]
// CHECK:STDOUT:       %bound_method.2e6: <bound method> = bound_method @AssignInt.%n.ref, %impl.elem0.76f
// CHECK:STDOUT:       %specific_fn: <specific function> = specific_function %impl.elem0.76f, @Int.as.AssignWith.impl.Op.1(%int_32) [concrete = %Int.as.AssignWith.impl.Op.specific_fn.c40]
// CHECK:STDOUT:       %bound_method.09a: <bound method> = bound_method @AssignInt.%n.ref, %specific_fn
// CHECK:STDOUT:       %Int.as.AssignWith.impl.Op.call: init %empty_tuple.type = call %bound_method.09a(@AssignInt.%n.ref, %.b65)
// CHECK:STDOUT:     }
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %tuple: %tuple.type = tuple_value (%inst.splice_block.426619.1) [concrete]
// CHECK:STDOUT:   %complete_type.782: <witness> = complete_type_witness %empty_tuple.type [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.2: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.de5: init %empty_tuple.type = splice_block %.f75 {}
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %empty_tuple: %empty_tuple.type = tuple_value () [concrete]
// CHECK:STDOUT:   %inst.splice_block.426619.3: <instruction> = inst_value [concrete] {
// CHECK:STDOUT:     %.ea2: %empty_tuple.type = splice_block %empty_tuple [concrete = %empty_tuple] {}
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.3b9: @Int.as.AssignWith.impl.2d9.%Int.as.AssignWith.impl.Op.type (%Int.as.AssignWith.impl.Op.type.ff6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Int.as.AssignWith.impl.2d9.%Int.as.AssignWith.impl.Op (constants.%Int.as.AssignWith.impl.Op.4b3)]
// CHECK:STDOUT:   %AssignWith.impl_witness_table.802 = impl_witness_table (%Core.import_ref.3b9), @Int.as.AssignWith.impl.2d9 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: generic fn @AssignInt(%U.loc7_24.2: type) {
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %.loc9_5.5: %tuple.type = assign_action %n.ref, %x.ref [template]
// CHECK:STDOUT:   %tuple.elem0: <instruction> = tuple_access %.loc9_5.5, element0 [template]
// CHECK:STDOUT:   %.loc9_5.6: type = type_of_inst %tuple.elem0 [template = %.loc9_5.6 (constants.%.1db)]
// CHECK:STDOUT:   %.loc9_5.7: @AssignInt.%.loc9_5.6 (%.1db) = splice_inst %tuple.elem0 [template = %.loc9_5.7 (constants.%.f42)]
// CHECK:STDOUT:   %require_complete.loc9: <witness> = require_complete_type %.loc9_5.6 [template = %require_complete.loc9 (constants.%require_complete.2fe)]
// CHECK:STDOUT:   %.loc9_5.8: <instruction> = convert_to_category_action %.loc9_5.2, element9 [template]
// CHECK:STDOUT:   %.loc9_5.9: @AssignInt.%.loc9_5.6 (%.1db) = splice_inst %.loc9_5.8 [template = %.loc9_5.9 (constants.%.9b7)]
// CHECK:STDOUT:   %.loc9_5.10: <instruction> = destroy_temporaries_action (%.loc9_5.8), invalid [template]
// CHECK:STDOUT:   %.loc9_5.11: %empty_tuple.type = splice_inst %.loc9_5.10 [template = %.loc9_5.11 (constants.%.8e7)]
// CHECK:STDOUT:
// CHECK:STDOUT:   fn(%n.param: ref %i32, %x.param: @AssignInt.%U.loc7_24.1 (%U.67d)) {
// CHECK:STDOUT:   !entry:
// CHECK:STDOUT:     %n.ref: ref %i32 = name_ref n, %n
// CHECK:STDOUT:     %x.ref: @AssignInt.%U.loc7_24.1 (%U.67d) = name_ref x, %x
// CHECK:STDOUT:     %.loc9_5.1: type = type_of_inst %tuple.elem0 [template = %.loc9_5.6 (constants.%.1db)]
// CHECK:STDOUT:     %.loc9_5.2: @AssignInt.%.loc9_5.6 (%.1db) = splice_inst %tuple.elem0 [template = %.loc9_5.7 (constants.%.f42)]
// CHECK:STDOUT:     %.loc9_5.3: @AssignInt.%.loc9_5.6 (%.1db) = splice_inst %.loc9_5.8 [template = %.loc9_5.9 (constants.%.9b7)]
// CHECK:STDOUT:     %.loc9_5.4: %empty_tuple.type = splice_inst %.loc9_5.10 [template = %.loc9_5.11 (constants.%.8e7)]
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignInt(constants.%U.67d) {
// CHECK:STDOUT:   %U.patt.loc7_24.2 => constants.%U.patt.3a0
// CHECK:STDOUT:   %U.loc7_24.1 => constants.%U.67d
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.51d1c4.1
// CHECK:STDOUT:   %x.param_patt.loc7_45.2 => constants.%x.param_patt.91d
// CHECK:STDOUT:   %x.patt.loc7_45.2 => constants.%x.patt.260
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: specific @AssignInt(constants.%i32) {
// CHECK:STDOUT:   %U.patt.loc7_24.2 => constants.%U.patt.3a0
// CHECK:STDOUT:   %U.loc7_24.1 => constants.%i32
// CHECK:STDOUT:   %pattern_type => constants.%pattern_type.d94
// CHECK:STDOUT:   %x.param_patt.loc7_45.2 => constants.%x.param_patt.051
// CHECK:STDOUT:   %x.patt.loc7_45.2 => constants.%x.patt.0f7
// CHECK:STDOUT:
// CHECK:STDOUT: !definition:
// CHECK:STDOUT:   %require_complete.loc7 => constants.%complete_type.f8a
// CHECK:STDOUT:   %.loc9_5.5 => constants.%tuple
// CHECK:STDOUT:   %tuple.elem0 => constants.%inst.splice_block.426619.1
// CHECK:STDOUT:   %.loc9_5.6 => constants.%empty_tuple.type
// CHECK:STDOUT:   %.loc9_5.7 => <not constant>
// CHECK:STDOUT:   %require_complete.loc9 => constants.%complete_type.782
// CHECK:STDOUT:   %.loc9_5.8 => constants.%inst.splice_block.426619.2
// CHECK:STDOUT:   %.loc9_5.9 => <not constant>
// CHECK:STDOUT:   %.loc9_5.10 => constants.%inst.splice_block.426619.3
// CHECK:STDOUT:   %.loc9_5.11 => constants.%empty_tuple
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- carbon_type_with_cpp_member_is_assigned_directly.carbon = $carbon_type_with_cpp_member_is_assigned_directly
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Holder: type = class_type @Holder [concrete]
// CHECK:STDOUT:   %C: type = class_type @C [concrete]
// CHECK:STDOUT:   %struct_type.c.9c9: type = struct_type {.c: %C} [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %empty_tuple.type: type = tuple_type () [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %tuple.type.d91: type = tuple_type (%C, %i32) [concrete]
// CHECK:STDOUT:   %Copy.type: type = facet_type <@Copy> [concrete]
// CHECK:STDOUT:   %C.C.type: type = fn_type @C.C [concrete]
// CHECK:STDOUT:   %C.C: %C.C.type = struct_value () [concrete]
// CHECK:STDOUT:   %const.a57: type = const_type %C [concrete]
// CHECK:STDOUT:   %ptr.0d3: type = ptr_type %const.a57 [concrete]
// CHECK:STDOUT:   %ptr.0a2: type = ptr_type %C [concrete]
// CHECK:STDOUT:   %C__carbon_thunk.type: type = fn_type @C__carbon_thunk [concrete]
// CHECK:STDOUT:   %C__carbon_thunk: %C__carbon_thunk.type = struct_value () [concrete]
// CHECK:STDOUT:   %C.Op.type: type = fn_type @C.Op [concrete]
// CHECK:STDOUT:   %C.Op: %C.Op.type = struct_value () [concrete]
// CHECK:STDOUT:   %custom_witness.d0d: <witness> = custom_witness (%C.Op), @Copy [concrete]
// CHECK:STDOUT:   %Copy.facet.ab1: %Copy.type = facet_value %C, (%custom_witness.d0d) [concrete]
// CHECK:STDOUT:   %Copy.WithSelf.Op.type.e90: type = fn_type @Copy.WithSelf.Op, @Copy.WithSelf(%Copy.facet.ab1) [concrete]
// CHECK:STDOUT:   %.677: type = fn_type_with_self_type %Copy.WithSelf.Op.type.e90, %Copy.facet.ab1 [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %tuple.type.f85: type = tuple_type (%C, Core.IntLiteral) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %C.C.decl: %C.C.type = fn_decl @C.C [concrete = constants.%C.C] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %C__carbon_thunk.decl: %C__carbon_thunk.type = fn_decl @C__carbon_thunk [concrete = constants.%C__carbon_thunk] {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   } {
// CHECK:STDOUT:     <elided>
// CHECK:STDOUT:   }
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%s.param: ref %struct_type.c.9c9, %t.param: ref %tuple.type.d91, %h.param: ref %Holder, %c.param: %C) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %s.ref: ref %struct_type.c.9c9 = name_ref s, %s
// CHECK:STDOUT:   %c.ref.loc20: %C = name_ref c, %c
// CHECK:STDOUT:   %.loc20_14.1: %struct_type.c.9c9 = struct_literal (%c.ref.loc20)
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT:   %impl.elem0.loc20: %.677 = impl_witness_access constants.%custom_witness.d0d, element0 [concrete = constants.%C.Op]
// CHECK:STDOUT:   %bound_method.loc20: <bound method> = bound_method %c.ref.loc20, %impl.elem0.loc20
// CHECK:STDOUT:   %.loc20_13.1: ref %C = temporary_storage
// CHECK:STDOUT:   %Op.ref.loc20: %C.C.type = name_ref Op, imports.%C.C.decl [concrete = constants.%C.C]
// CHECK:STDOUT:   %.loc20_14.2: ref %C = struct_access %s.ref, element0
// CHECK:STDOUT:   %.loc20_13.2: ref %C = value_as_ref %c.ref.loc20
// CHECK:STDOUT:   %addr.loc20_13.1: %ptr.0a2 = addr_of %.loc20_13.2
// CHECK:STDOUT:   %.loc20_13.3: %ptr.0d3 = as_compatible %addr.loc20_13.1
// CHECK:STDOUT:   %.loc20_13.4: %ptr.0d3 = converted %addr.loc20_13.1, %.loc20_13.3
// CHECK:STDOUT:   %addr.loc20_13.2: %ptr.0a2 = addr_of %.loc20_14.2
// CHECK:STDOUT:   %C__carbon_thunk.call.loc20: init %empty_tuple.type = call imports.%C__carbon_thunk.decl(%.loc20_13.4, %addr.loc20_13.2)
// CHECK:STDOUT:   %.loc20_13.5: init %C to %.loc20_14.2 = mark_in_place_init %C__carbon_thunk.call.loc20
// CHECK:STDOUT:   %.loc20_14.3: init %struct_type.c.9c9 to %s.ref = struct_init (%.loc20_13.5)
// CHECK:STDOUT:   %.loc20_5: init %struct_type.c.9c9 = converted %.loc20_14.1, %.loc20_14.3
// CHECK:STDOUT:   assign %s.ref, %.loc20_5
// CHECK:STDOUT:   %t.ref: ref %tuple.type.d91 = name_ref t, %t
// CHECK:STDOUT:   %c.ref.loc21: %C = name_ref c, %c
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %.loc21_12.1: %tuple.type.f85 = tuple_literal (%c.ref.loc21, %int_1)
// CHECK:STDOUT:   %impl.elem0.loc21_8: %.677 = impl_witness_access constants.%custom_witness.d0d, element0 [concrete = constants.%C.Op]
// CHECK:STDOUT:   %bound_method.loc21_8: <bound method> = bound_method %c.ref.loc21, %impl.elem0.loc21_8
// CHECK:STDOUT:   %.loc21_8.1: ref %C = temporary_storage
// CHECK:STDOUT:   %Op.ref.loc21: %C.C.type = name_ref Op, imports.%C.C.decl [concrete = constants.%C.C]
// CHECK:STDOUT:   %tuple.elem0: ref %C = tuple_access %t.ref, element0
// CHECK:STDOUT:   %.loc21_8.2: ref %C = value_as_ref %c.ref.loc21
// CHECK:STDOUT:   %addr.loc21_8.1: %ptr.0a2 = addr_of %.loc21_8.2
// CHECK:STDOUT:   %.loc21_8.3: %ptr.0d3 = as_compatible %addr.loc21_8.1
// CHECK:STDOUT:   %.loc21_8.4: %ptr.0d3 = converted %addr.loc21_8.1, %.loc21_8.3
// CHECK:STDOUT:   %addr.loc21_8.2: %ptr.0a2 = addr_of %tuple.elem0
// CHECK:STDOUT:   %C__carbon_thunk.call.loc21: init %empty_tuple.type = call imports.%C__carbon_thunk.decl(%.loc21_8.4, %addr.loc21_8.2)
// CHECK:STDOUT:   %.loc21_8.5: init %C to %tuple.elem0 = mark_in_place_init %C__carbon_thunk.call.loc21
// CHECK:STDOUT:   %impl.elem0.loc21_12: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc21_12.1: <bound method> = bound_method %int_1, %impl.elem0.loc21_12 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound]
// CHECK:STDOUT:   %specific_fn: <specific function> = specific_function %impl.elem0.loc21_12, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc21_12.2: <bound method> = bound_method %int_1, %specific_fn [concrete = constants.%bound_method]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call: init %i32 = call %bound_method.loc21_12.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc21_12.2: init %i32 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %tuple.elem1: ref %i32 = tuple_access %t.ref, element1
// CHECK:STDOUT:   %.loc21_12.3: init %i32 to %tuple.elem1 = in_place_init %.loc21_12.2 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc21_12.4: init %tuple.type.d91 to %t.ref = tuple_init (%.loc21_8.5, %.loc21_12.3)
// CHECK:STDOUT:   %.loc21_5: init %tuple.type.d91 = converted %.loc21_12.1, %.loc21_12.4
// CHECK:STDOUT:   assign %t.ref, %.loc21_5
// CHECK:STDOUT:   %h.ref: ref %Holder = name_ref h, %h
// CHECK:STDOUT:   %c.ref.loc22: %C = name_ref c, %c
// CHECK:STDOUT:   %.loc22_14.1: %struct_type.c.9c9 = struct_literal (%c.ref.loc22)
// CHECK:STDOUT:   %impl.elem0.loc22: %.677 = impl_witness_access constants.%custom_witness.d0d, element0 [concrete = constants.%C.Op]
// CHECK:STDOUT:   %bound_method.loc22: <bound method> = bound_method %c.ref.loc22, %impl.elem0.loc22
// CHECK:STDOUT:   %.loc22_13.1: ref %C = temporary_storage
// CHECK:STDOUT:   %Op.ref.loc22: %C.C.type = name_ref Op, imports.%C.C.decl [concrete = constants.%C.C]
// CHECK:STDOUT:   %.loc22_14.2: ref %C = class_element_access %h.ref, element0
// CHECK:STDOUT:   %.loc22_13.2: ref %C = value_as_ref %c.ref.loc22
// CHECK:STDOUT:   %addr.loc22_13.1: %ptr.0a2 = addr_of %.loc22_13.2
// CHECK:STDOUT:   %.loc22_13.3: %ptr.0d3 = as_compatible %addr.loc22_13.1
// CHECK:STDOUT:   %.loc22_13.4: %ptr.0d3 = converted %addr.loc22_13.1, %.loc22_13.3
// CHECK:STDOUT:   %addr.loc22_13.2: %ptr.0a2 = addr_of %.loc22_14.2
// CHECK:STDOUT:   %C__carbon_thunk.call.loc22: init %empty_tuple.type = call imports.%C__carbon_thunk.decl(%.loc22_13.4, %addr.loc22_13.2)
// CHECK:STDOUT:   %.loc22_13.5: init %C to %.loc22_14.2 = mark_in_place_init %C__carbon_thunk.call.loc22
// CHECK:STDOUT:   %.loc22_14.3: init %Holder to %h.ref = class_init (%.loc22_13.5)
// CHECK:STDOUT:   %.loc22_5: init %Holder = converted %.loc22_14.1, %.loc22_14.3
// CHECK:STDOUT:   assign %h.ref, %.loc22_5
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: --- carbon_class_seen_by_cpp_is_assigned_directly.carbon = $carbon_class_seen_by_cpp_is_assigned_directly
// CHECK:STDOUT:
// CHECK:STDOUT: constants {
// CHECK:STDOUT:   type: type = facet_type <type> [concrete]
// CHECK:STDOUT:   %Point: type = class_type @Point [concrete]
// CHECK:STDOUT:   %int_32: Core.IntLiteral = int_value 32 [concrete]
// CHECK:STDOUT:   %i32: type = class_type @Int, @Int(%int_32) [concrete]
// CHECK:STDOUT:   %Box: type = class_type @Box [concrete]
// CHECK:STDOUT:   %Box.elem: type = unbound_element_type %Box, %Point [concrete]
// CHECK:STDOUT:   %int_1.5b8: Core.IntLiteral = int_value 1 [concrete]
// CHECK:STDOUT:   %int_2.ecc: Core.IntLiteral = int_value 2 [concrete]
// CHECK:STDOUT:   %struct_type.x.y.4cf: type = struct_type {.x: Core.IntLiteral, .y: Core.IntLiteral} [concrete]
// CHECK:STDOUT:   %struct.004: %struct_type.x.y.4cf = struct_value (%int_1.5b8, %int_2.ecc) [concrete]
// CHECK:STDOUT:   %ImplicitAs.type.6b0: type = facet_type <@ImplicitAs, @ImplicitAs(%i32)> [concrete]
// CHECK:STDOUT:   %To: Core.IntLiteral = symbolic_binding To, 0 [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%To) [symbolic]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6 = struct_value () [symbolic]
// CHECK:STDOUT:   %ImplicitAs.impl_witness.d73: <witness> = impl_witness imports.%ImplicitAs.impl_witness_table.f53, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %ImplicitAs.facet: %ImplicitAs.type.6b0 = facet_value Core.IntLiteral, (%ImplicitAs.impl_witness.d73) [concrete]
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.type.58f: type = fn_type @ImplicitAs.WithSelf.Convert, @ImplicitAs.WithSelf(%i32, %ImplicitAs.facet) [concrete]
// CHECK:STDOUT:   %.33a: type = fn_type_with_self_type %ImplicitAs.WithSelf.Convert.type.58f, %ImplicitAs.facet [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766: type = fn_type @Core.IntLiteral.as.ImplicitAs.impl.Convert, @Core.IntLiteral.as.ImplicitAs.impl.6b6(%int_32) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60: %Core.IntLiteral.as.ImplicitAs.impl.Convert.type.766 = struct_value () [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn: <specific function> = specific_function %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60, @Core.IntLiteral.as.ImplicitAs.impl.Convert(%int_32) [concrete]
// CHECK:STDOUT:   %bound_method.3bd: <bound method> = bound_method %int_1.5b8, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_1.68a: %i32 = int_value 1 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8a6: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.a55: <bound method> = bound_method %int_2.ecc, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_2.2e0: %i32 = int_value 2 [concrete]
// CHECK:STDOUT:   %Point.val.fc5: %Point = struct_value (%int_1.68a, %int_2.2e0) [concrete]
// CHECK:STDOUT:   %int_3.1ba: Core.IntLiteral = int_value 3 [concrete]
// CHECK:STDOUT:   %int_4.0c1: Core.IntLiteral = int_value 4 [concrete]
// CHECK:STDOUT:   %struct.a0d: %struct_type.x.y.4cf = struct_value (%int_3.1ba, %int_4.0c1) [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b3c: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.fb0: <bound method> = bound_method %int_3.1ba, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_3.9f3: %i32 = int_value 3 [concrete]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.776: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.f60 [concrete]
// CHECK:STDOUT:   %bound_method.7fa: <bound method> = bound_method %int_4.0c1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn [concrete]
// CHECK:STDOUT:   %int_4.6bf: %i32 = int_value 4 [concrete]
// CHECK:STDOUT:   %Point.val.860: %Point = struct_value (%int_3.9f3, %int_4.6bf) [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: imports {
// CHECK:STDOUT:   %Core.import_ref.e47: @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert.type (%Core.IntLiteral.as.ImplicitAs.impl.Convert.type.3c6) = import_ref Core//prelude/types/int, loc{{\d+_\d+}}, loaded [symbolic = @Core.IntLiteral.as.ImplicitAs.impl.6b6.%Core.IntLiteral.as.ImplicitAs.impl.Convert (constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.6f2)]
// CHECK:STDOUT:   %ImplicitAs.impl_witness_table.f53 = impl_witness_table (%Core.import_ref.e47), @Core.IntLiteral.as.ImplicitAs.impl.6b6 [concrete]
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: fn @F(%b.param: ref %Box, %p.param: ref %Point) {
// CHECK:STDOUT: !entry:
// CHECK:STDOUT:   %p.ref: ref %Point = name_ref p, %p
// CHECK:STDOUT:   %int_1: Core.IntLiteral = int_value 1 [concrete = constants.%int_1.5b8]
// CHECK:STDOUT:   %int_2: Core.IntLiteral = int_value 2 [concrete = constants.%int_2.ecc]
// CHECK:STDOUT:   %.loc19_22.1: %struct_type.x.y.4cf = struct_literal (%int_1, %int_2) [concrete = constants.%struct.004]
// CHECK:STDOUT:   %impl.elem0.loc19_22.1: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc19_22.1: <bound method> = bound_method %int_1, %impl.elem0.loc19_22.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.282]
// CHECK:STDOUT:   %specific_fn.loc19_22.1: <specific function> = specific_function %impl.elem0.loc19_22.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc19_22.2: <bound method> = bound_method %int_1, %specific_fn.loc19_22.1 [concrete = constants.%bound_method.3bd]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19_22.1: init %i32 = call %bound_method.loc19_22.2(%int_1) [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc19_22.2: init %i32 = converted %int_1, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19_22.1 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %.loc19_22.3: ref %i32 = class_element_access %p.ref, element0
// CHECK:STDOUT:   %.loc19_22.4: init %i32 to %.loc19_22.3 = in_place_init %.loc19_22.2 [concrete = constants.%int_1.68a]
// CHECK:STDOUT:   %impl.elem0.loc19_22.2: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc19_22.3: <bound method> = bound_method %int_2, %impl.elem0.loc19_22.2 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.8a6]
// CHECK:STDOUT:   %specific_fn.loc19_22.2: <specific function> = specific_function %impl.elem0.loc19_22.2, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc19_22.4: <bound method> = bound_method %int_2, %specific_fn.loc19_22.2 [concrete = constants.%bound_method.a55]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19_22.2: init %i32 = call %bound_method.loc19_22.4(%int_2) [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc19_22.5: init %i32 = converted %int_2, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc19_22.2 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc19_22.6: ref %i32 = class_element_access %p.ref, element1
// CHECK:STDOUT:   %.loc19_22.7: init %i32 to %.loc19_22.6 = in_place_init %.loc19_22.5 [concrete = constants.%int_2.2e0]
// CHECK:STDOUT:   %.loc19_22.8: init %Point to %p.ref = class_init (%.loc19_22.4, %.loc19_22.7) [concrete = constants.%Point.val.fc5]
// CHECK:STDOUT:   %.loc19_5: init %Point = converted %.loc19_22.1, %.loc19_22.8 [concrete = constants.%Point.val.fc5]
// CHECK:STDOUT:   assign %p.ref, %.loc19_5
// CHECK:STDOUT:   %b.ref: ref %Box = name_ref b, %b
// CHECK:STDOUT:   %value.ref: %Box.elem = name_ref value, @Box.%field_decl [concrete = @Box.%field_decl]
// CHECK:STDOUT:   %.loc20_4: ref %Point = class_element_access %b.ref, element0
// CHECK:STDOUT:   %int_3: Core.IntLiteral = int_value 3 [concrete = constants.%int_3.1ba]
// CHECK:STDOUT:   %int_4: Core.IntLiteral = int_value 4 [concrete = constants.%int_4.0c1]
// CHECK:STDOUT:   %.loc20_28.1: %struct_type.x.y.4cf = struct_literal (%int_3, %int_4) [concrete = constants.%struct.a0d]
// CHECK:STDOUT:   %impl.elem0.loc20_28.1: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc20_28.1: <bound method> = bound_method %int_3, %impl.elem0.loc20_28.1 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.b3c]
// CHECK:STDOUT:   %specific_fn.loc20_28.1: <specific function> = specific_function %impl.elem0.loc20_28.1, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc20_28.2: <bound method> = bound_method %int_3, %specific_fn.loc20_28.1 [concrete = constants.%bound_method.fb0]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20_28.1: init %i32 = call %bound_method.loc20_28.2(%int_3) [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc20_28.2: init %i32 = converted %int_3, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20_28.1 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %.loc20_28.3: ref %i32 = class_element_access %.loc20_4, element0
// CHECK:STDOUT:   %.loc20_28.4: init %i32 to %.loc20_28.3 = in_place_init %.loc20_28.2 [concrete = constants.%int_3.9f3]
// CHECK:STDOUT:   %impl.elem0.loc20_28.2: %.33a = impl_witness_access constants.%ImplicitAs.impl_witness.d73, element0 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.f60]
// CHECK:STDOUT:   %bound_method.loc20_28.3: <bound method> = bound_method %int_4, %impl.elem0.loc20_28.2 [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.bound.776]
// CHECK:STDOUT:   %specific_fn.loc20_28.2: <specific function> = specific_function %impl.elem0.loc20_28.2, @Core.IntLiteral.as.ImplicitAs.impl.Convert(constants.%int_32) [concrete = constants.%Core.IntLiteral.as.ImplicitAs.impl.Convert.specific_fn]
// CHECK:STDOUT:   %bound_method.loc20_28.4: <bound method> = bound_method %int_4, %specific_fn.loc20_28.2 [concrete = constants.%bound_method.7fa]
// CHECK:STDOUT:   %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20_28.2: init %i32 = call %bound_method.loc20_28.4(%int_4) [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %.loc20_28.5: init %i32 = converted %int_4, %Core.IntLiteral.as.ImplicitAs.impl.Convert.call.loc20_28.2 [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %.loc20_28.6: ref %i32 = class_element_access %.loc20_4, element1
// CHECK:STDOUT:   %.loc20_28.7: init %i32 to %.loc20_28.6 = in_place_init %.loc20_28.5 [concrete = constants.%int_4.6bf]
// CHECK:STDOUT:   %.loc20_28.8: init %Point to %.loc20_4 = class_init (%.loc20_28.4, %.loc20_28.7) [concrete = constants.%Point.val.860]
// CHECK:STDOUT:   %.loc20_11: init %Point = converted %.loc20_28.1, %.loc20_28.8 [concrete = constants.%Point.val.860]
// CHECK:STDOUT:   assign %.loc20_4, %.loc20_11
// CHECK:STDOUT:   <elided>
// CHECK:STDOUT: }
// CHECK:STDOUT:
