// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/assign_with_carbon_impl.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/assign_with_carbon_impl.carbon

// --- carbon_impl_for_cpp_right_operand.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct X {
  int n;
};
''';

class C {
  var n: i32;
}

impl C as Core.AssignWith(Cpp.X) {
  fn Op(ref self, other: Cpp.X) { self.n = other.n; }
}

// The right operand is a C++ class, so a C++ `operator=` is looked for first.
// There is none that takes these operands, and the Carbon impl is called.
fn F(ref c: C, x: Cpp.X) {
  //@dump-sem-ir-begin
  c = x;
  //@dump-sem-ir-end
}
