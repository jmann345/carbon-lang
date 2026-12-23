// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/return/fail_ref_return.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/return/fail_ref_return.carbon

fn F() -> ref i32 {
  // CHECK:STDERR:        ╭─┤ fail_ref_return.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return 0;
  // CHECK:STDERR:        ·   ┳━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot bind reference of type `i32` to expression of type
  // CHECK:STDERR:        ·      ┃        `Core.IntLiteral`
  // CHECK:STDERR:        ·      ┃        [ConversionFailureRefBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return 0;
}

fn G(ref n: const i32) -> ref i32 {
  // CHECK:STDERR:        ╭─┤ fail_ref_return.carbon:[[@LINE+7]]:3
  // CHECK:STDERR: ->     │   return n;
  // CHECK:STDERR:        ·   ━┳━━━━━━━
  // CHECK:STDERR:        ·    ┗━━┫ error: cannot implicitly convert expression of type `const i32` to `i32`
  // CHECK:STDERR:        ·       ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return n;
}
