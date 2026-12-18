// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/ref_self_operator_impls.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/ref_self_operator_impls.carbon

// ============================================================================
// A C++ class, struct or union implements `Core.Inc`, `Core.Dec` and the
// compound-assignment interfaces, whose `Op` takes `ref self`, by the operator
// that C++ overload resolution selects for a non-const lvalue object.
// ============================================================================

// --- fallback_object_is_ref.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct U {};
struct C {
  C& operator+=(const U&&);
};
''';

// `u` names a variable, so C++ finds no viable `operator+=` for the operands as
// written, and the C++ impl of `Core.AddAssignWith(Cpp.U)` is called. Its
// object is `c` itself, not a value of it.
fn F(ref c: Cpp.C, ref u: Cpp.U) {
  //@dump-sem-ir-begin
  c += u;
  //@dump-sem-ir-end
}

// --- generic_nonmember_lvalue.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct U {};
struct N {};
N& operator+=(N& n, U u);
N& operator++(N& n);
''';

fn AddAssign[U: type, T: Core.AddAssignWith(U)](ref x: T, y: U) {
  x += y;
}

fn Inc[T: Core.Inc](ref x: T) {
  ++x;
}

// A non-member operator that takes `N&` is viable for the object.
fn F(ref n: Cpp.N, u: Cpp.U) {
  //@dump-sem-ir-begin
  AddAssign(ref n, u);
  Inc(ref n);
  //@dump-sem-ir-end
}

// --- generic_ref_qualified_pair.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct P {
  P& operator+=(int) &;
  P& operator+=(int) &&;
  P& operator++() &;
  P& operator++() &&;
};
''';

fn AddAssign[U: type, T: Core.AddAssignWith(U)](ref x: T, y: U) {
  x += y;
}

fn Inc[T: Core.Inc](ref x: T) {
  ++x;
}

// The overloads declared `&` are selected, and their object is passed by
// reference.
fn F(ref p: Cpp.P, n: i32) {
  //@dump-sem-ir-begin
  AddAssign(ref p, n);
  Inc(ref p);
  //@dump-sem-ir-end
}

// --- fail_generic_rvalue_qualified.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct R {
  R& operator+=(int) &&;
};
''';

fn AddAssign[U: type, T: Core.AddAssignWith(U)](ref x: T, y: U) {
  x += y;
}

// An operator declared `&&` is not viable for an lvalue object, so `Cpp.R`
// does not implement `Core.AddAssignWith(i32)`.
fn F(ref r: Cpp.R, n: i32) {
  AddAssign(ref r, n);
}

// --- fail_carbon_self_nonmember_lvalue.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct U {};
int& operator+=(int& i, U u);
''';

fn AddAssign[U: type, T: Core.AddAssignWith(U)](ref x: T, y: U) {
  x += y;
}

// A `Self` that is not imported from C++ keeps the prvalue object model, so the
// non-member above is not viable for `i32` and no C++ impl is built.
fn F(ref i: i32, u: Cpp.U) {
  AddAssign(ref i, u);
}
