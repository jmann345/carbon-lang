// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/assign_value_operand_fallback.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/assign_value_operand_fallback.carbon

// ============================================================================
// When C++ overload resolution finds no viable `operator=` for the operands as
// written, an assignment looks up `Core.AssignWith(U)`. Impl lookup builds the
// C++ impl for a value right operand and selects it ahead of a Carbon impl.
// ============================================================================

// --- const_rvalue_only.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct U {};
struct C {
  C& operator=(const U&&);
};
''';

// `u` names a variable, so C++ finds no viable `operator=` for it. The C++
// impl of `Core.AssignWith(Cpp.U)` treats `u` as a value, which binds to
// `const U&&`, and its `Op` is called. C++ rejects `c = u`.
fn RefRightOperand(ref c: Cpp.C, ref u: Cpp.U) {
  //@dump-sem-ir-begin
  c = u;
  //@dump-sem-ir-end
}

// A value right operand selects `operator=` in the lookup for the operands as
// written, and no impl is looked up.
fn ValueRightOperand(ref c: Cpp.C, u: Cpp.U) {
  //@dump-sem-ir-begin
  c = u;
  //@dump-sem-ir-end
}

// --- cpp_impl_over_carbon_impl.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct V {};
struct D {
  D& operator=(const V&&);
  int n;
};
''';

impl Cpp.D as Core.AssignWith(Cpp.V) {
  fn Op(ref self, _: Cpp.V) { self.n = 1; }
}

// The C++ impl is selected, not the Carbon impl above. This pins the current
// default: impl lookup lets any C++ impl replace a Carbon one, and whether a
// Carbon impl should win instead is open upstream.
fn F(ref d: Cpp.D, ref v: Cpp.V) {
  //@dump-sem-ir-begin
  d = v;
  //@dump-sem-ir-end
}

// --- generic_calls_the_same_operator.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Y {};
// `g = y` with `y` naming a variable finds no viable `operator=` as written.
struct G {
  G& operator=(const Y&&);
};
''';

fn AssignGeneric[T: Core.AssignWith(Cpp.Y)](ref t: T, ref y: Cpp.Y) {
  t = y;
}

// The generic is given the same C++ impl that `g = y` selects.
fn F(ref g: Cpp.G, ref y: Cpp.Y) {
  //@dump-sem-ir-begin
  AssignGeneric(ref g, ref y);
  g = y;
  //@dump-sem-ir-end
}

// --- fail_deleted_for_value.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct X {};
struct F {
  F& operator=(const X&&) = delete;
};
''';

fn G(ref f: Cpp.F, ref x: Cpp.X) {
  //@dump-sem-ir-begin
  f = x;
  //@dump-sem-ir-end
}

// --- fail_deleted_for_value_with_carbon_impl.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct X {};
struct H {
  H& operator=(const X&&) = delete;
  int n;
};
''';

impl Cpp.H as Core.AssignWith(Cpp.X) {
  fn Op(ref self, _: Cpp.X) { self.n = 1; }
}

// C++ finds no viable `operator=` for `x` as written. For a value it selects
// the deleted `operator=`, and that selection, not the Carbon impl above,
// decides the statement.
fn F(ref h: Cpp.H, ref x: Cpp.X) {
  //@dump-sem-ir-begin
  h = x;
  //@dump-sem-ir-end
}

// --- fail_deleted_for_value_generic_with_carbon_impl.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct X {};
struct H {
  H& operator=(const X&&) = delete;
  int n;
};
''';

impl Cpp.H as Core.AssignWith(Cpp.X) {
  fn Op(ref self, _: Cpp.X) { self.n = 1; }
}

fn AssignGeneric[T: Core.AssignWith(Cpp.X)](ref t: T, ref x: Cpp.X) {
  t = x;
}

// The generic is not given the Carbon impl: the C++ selection for a value is
// the deleted `operator=`, as it is for `h = x`.
fn F(ref h: Cpp.H, ref x: Cpp.X) {
  //@dump-sem-ir-begin
  AssignGeneric(ref h, ref x);
  //@dump-sem-ir-end
}

// --- fail_ambiguous_for_value_with_carbon_impl.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct P {};
struct Q {};
struct U {
  operator P() const&&;
  operator Q() const&&;
};
struct A {
  A& operator=(P);
  A& operator=(Q);
  int n;
};
''';

impl Cpp.A as Core.AssignWith(Cpp.U) {
  fn Op(ref self, _: Cpp.U) { self.n = 1; }
}

// The conversions of `U` need an rvalue, so C++ finds no viable `operator=`
// for `u` as written. For a value both conversions apply, the selection is
// ambiguous, and the Carbon impl above is not reached.
fn F(ref a: Cpp.A, ref u: Cpp.U) {
  //@dump-sem-ir-begin
  a = u;
  //@dump-sem-ir-end
}
