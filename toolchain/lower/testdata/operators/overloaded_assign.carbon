// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/operators/overloaded_assign.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/operators/overloaded_assign.carbon

class Counter {
  var n: i32;
}

impl Counter as Core.AssignWith(i32) {
  fn Op(ref self, other: i32) { self.n = other; }
}

// Calls `Op`.
fn Set(ref c: Counter, n: i32) {
  c = n;
}

// Stores the fields directly: `Counter` has no impl for a struct literal.
fn Reset(ref c: Counter) {
  c = {.n = 0};
}
