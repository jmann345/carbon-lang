// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/function/call/fail_var_param_note_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/function/call/fail_var_param_note_holdout.carbon

// --- fail_thunk_into_var_param.carbon

library "[[@TEST_NAME]]";

interface J { fn F(self: bool, b: bool) -> bool; }

class C {
  impl as J {
    // A compiler-made thunk forwards the interface's `b: bool` into the `var`
    // parameter `b: Self`, whose initialization fails.
    fn F(self: bool, var b: Self) -> bool;
  }
}

// --- var_param_lib.carbon

library "[[@TEST_NAME]]";

fn TakeVar(unused var a: i32) {}

// --- fail_imported_var_param.carbon

library "[[@TEST_NAME]]";

import library "var_param_lib";

fn F() {
  TakeVar(1.0);
}

// --- fail_error_argument_to_var_param.carbon

library "[[@TEST_NAME]]";

fn G(unused var a: i32) {}

fn F() {
  G(undeclared);
}
