// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/match/fail_guard_non_bool.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/match/fail_guard_non_bool.carbon

// A guard is a boolean condition: a guard expression that does not
// implicitly convert to `bool` is a real conversion error at the guard
// expression (no longer a "semantics TODO" — re-platform plan S2d).

fn F(x: i32) -> i32 {
  match (x) {
    // CHECK:STDERR:        ╭─┤ fail_guard_non_bool.carbon:[[@LINE+11]]:16
    // CHECK:STDERR: ->     │     case 0 if (x + 1) => { return 1; }
    // CHECK:STDERR:        ·                ┳━━━━
    // CHECK:STDERR:        ·                ┗━━┫ error: cannot implicitly convert expression of type `i32` to
    // CHECK:STDERR:        ·                │  ┃        `bool`
    // CHECK:STDERR:        ·                │  ┃        [ConversionFailure]
    // CHECK:STDERR:        ·                ╰────┤ type `i32` does not implement interface
    // CHECK:STDERR:        ·                     │ `Core.ImplicitAs(bool)`
    // CHECK:STDERR:        ·                     │ [MissingImplInMemberAccessInContext]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case 0 if (x + 1) => { return 1; }
    default => { return 0; }
  }
  return -1;
}
