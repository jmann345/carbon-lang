// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/assign_right_operand_forms.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/assign_right_operand_forms.carbon

// ============================================================================
// What reaches C++ as the right operand of an assignment to a C++ class
// decides whether a Carbon impl of `Core.AssignWith` can be called. Each split
// has an impl that matches the operands exactly.
// ============================================================================

// --- fail_todo_unmapped_right_operand_does_not_reach_carbon_impl.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct N {
  int n;
};
''';

impl Cpp.N as Core.AssignWith((i32, i32)*) {
  fn Op(ref self, unused other: (i32, i32)*) { self.n = 1; }
}

// TODO: Call the impl. A pointer to a tuple is not decomposed and has no C++
// type, so building the arguments for the C++ lookup of `operator=` fails
// before any candidate is considered, and the impl is not reached.
fn F(ref a: Cpp.N, p: (i32, i32)*) {
  a = p;
}

// --- tuple_object_selects_cpp_operator_over_carbon_impl.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Pt {
  Pt(int x, int y);
  auto operator=(const Pt&) -> Pt&;
  int first;
};
''';

impl Cpp.Pt as Core.AssignWith((i32, i32)) {
  fn Op(ref self, other: (i32, i32)) { self.first = other.0; }
}

// A tuple object is offered to C++ as a braced list of its elements, as a tuple
// literal is. `Pt(int, int)` makes `operator=(const Pt&)` viable, so it is
// called on a temporary built from `t`, and the impl is not called.
fn F(ref p: Cpp.Pt, t: (i32, i32)) {
  //@dump-sem-ir-begin
  p = t;
  //@dump-sem-ir-end
}

// --- fail_todo_tuple_object_selects_cpp_aggregate_over_carbon_impl.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct P {
  int x;
  int y;
};
''';

impl Cpp.P as Core.AssignWith((i32, i32)) {
  fn Op(ref self, other: (i32, i32)) {
    self.x = other.0;
    self.y = other.1;
  }
}

// TODO: C++ accepts the braced list of the elements of `t` for the implicit
// `operator=` of the aggregate `P`, so that operator is selected and the impl
// is not reached. Carbon cannot build the `P` temporary from a tuple yet.
fn F(ref a: Cpp.P, t: (i32, i32)) {
  a = t;
}
