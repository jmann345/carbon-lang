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
    fn Convert(self) -> Cpp.N { return Cpp.N.Make(); }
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

// C++ has no `operator=` of `N` that takes a `bool`, and the Carbon impl is
// called.
fn F(ref a: Cpp.N) {
  //@dump-sem-ir-begin
  a = true;
  //@dump-sem-ir-end
}

// ============================================================================
// A tuple or struct literal on the right is a braced initializer list in C++:
// a temporary of the class is built from it and assigned.
// ============================================================================

// --- struct_literal_to_aggregate.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct P {
  int x;
  int y;
};
''';

fn F(ref a: Cpp.P) {
  //@dump-sem-ir-begin
  a = {.x = 1, .y = 2};
  //@dump-sem-ir-end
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
// Assigned directly, as before.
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

// --- todo_adapter_is_assigned_directly.carbon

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

// TODO: The type of `a` is a Carbon class, so the C++ object in it is
// initialized over and its `operator=` is not called.
fn F(ref a: W, b: W) {
  //@dump-sem-ir-begin
  a = b;
  //@dump-sem-ir-end
}

// --- todo_symbolic_right_operand_is_assigned_directly.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  auto operator=(const C&) -> C&;
};
''';

// TODO: Decide this when the generic is given its type. C++ operator lookup
// needs a concrete type, so `t` is converted to `Cpp.C` and `c` is
// initialized over.
fn F[T: Core.ImplicitAs(Cpp.C)](ref c: Cpp.C, t: T) {
  //@dump-sem-ir-begin
  c = t;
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
    fn Convert(self) -> Cpp.N { return Cpp.N.Make(); }
  }
}

// TODO: `w` converts to `Cpp.N` through a Carbon impl. C++ decides which right
// operands are accepted, and to C++ `Wrapper` is a class with no conversion to
// `N`, so no `operator=` is viable. `a = w as Cpp.N;` works.
fn F(ref a: Cpp.N, w: Wrapper) {
  a = w;
}

// --- fail_right_operand_without_cpp_type.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct N {
  int n;
};
''';

// A tuple object has no C++ type.
fn F(ref a: Cpp.N, t: (i32, i32)) {
  a = t;
}

// --- fail_const_left_operand.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Cell {
  auto operator=(int n) -> Cell&;
};
''';

fn F(c: const Cpp.Cell*) {
  *c = 42;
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
  b.value = q;
}
