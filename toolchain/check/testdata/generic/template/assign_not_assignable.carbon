// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/assign_not_assignable.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/assign_not_assignable.carbon

// --- fail_value_parameter.carbon
library "[[@TEST_NAME]]";

// Both operands are template-dependent, but the left operand is a value, so
// the assignment is rejected when the template is checked and no assignment
// action is made: neither specific diagnoses it again.
fn F[template T: type](t: T, u: T) {
  // CHECK:STDERR:        ╭─┤ fail_value_parameter.carbon:[[@LINE+6]]:3
  // CHECK:STDERR: ->     │   t = u;
  // CHECK:STDERR:        ·   ┳
  // CHECK:STDERR:        ·   ┗━━┫ error: expression is not assignable [AssignmentToNonAssignable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  t = u;
}

fn G() {
  var a: i32 = 1;
  F(a, a);
  var b: bool = true;
  F(b, b);
}

// --- fail_const_pointee.carbon
library "[[@TEST_NAME]]";

// The left operand is a durable reference of template-dependent type, but its
// type is `const`, which is known when the template is checked.
fn F[template T: type](p: const T*, u: T) {
  // CHECK:STDERR:        ╭─┤ fail_const_pointee.carbon:[[@LINE+6]]:3
  // CHECK:STDERR: ->     │   *p = u;
  // CHECK:STDERR:        ·   ━┳
  // CHECK:STDERR:        ·    ┗━━┫ error: expression is not assignable [AssignmentToNonAssignable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  *p = u;
}

fn G() {
  var c: const i32 = 0;
  var v: i32 = 1;
  F(&c, v);
}
