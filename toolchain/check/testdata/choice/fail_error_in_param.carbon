// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/choice/fail_error_in_param.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/choice/fail_error_in_param.carbon

// --- fail_choice.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_choice.carbon:[[@LINE+6]]:13
// CHECK:STDERR: ->     │ choice C(T: Undefined) {
// CHECK:STDERR:        ·             ━━━━┳━━━━
// CHECK:STDERR:        ·                 ┗━━┫ error: name `Undefined` not found [NameNotFound]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
choice C(T: Undefined) {
  Some(a: i32),
  None
}

fn Use() {
  let unused c: C(1) = C(1).Some(1);
}
