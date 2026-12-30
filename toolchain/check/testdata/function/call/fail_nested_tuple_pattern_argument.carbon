// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/function/call/fail_nested_tuple_pattern_argument.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/function/call/fail_nested_tuple_pattern_argument.carbon

// --- fail_outer_size.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_outer_size.carbon:[[@LINE+8]]:10
// CHECK:STDERR: ->     │ fn Tuple(((unused a: i32, unused ref b: i32), unused c: i32)) {}
// CHECK:STDERR:        ·          ━━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·            ┗━━┫ error: tuple pattern expects 2 elements, but tuple literal has 3
// CHECK:STDERR:        ·            │  ┃        [TuplePatternSizeDoesntMatchLiteral]
// CHECK:STDERR:        ·            ╰────┤ initializing function parameter [InCallToFunctionParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Tuple(((unused a: i32, unused ref b: i32), unused c: i32)) {}
// CHECK:STDERR:        ╭─┤ fail_outer_size.carbon:[[@LINE+8]]:11
// CHECK:STDERR: ->     │ fn Struct(({.a = unused ref a: i32}, unused c: i32)) {}
// CHECK:STDERR:        ·           ━┳━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·            ┗━━┫ error: tuple pattern expects 2 elements, but tuple literal has 3
// CHECK:STDERR:        ·            │  ┃        [TuplePatternSizeDoesntMatchLiteral]
// CHECK:STDERR:        ·            ╰────┤ initializing function parameter [InCallToFunctionParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Struct(({.a = unused ref a: i32}, unused c: i32)) {}

fn Call(ref x: i32) {
  // An error in the argument of the outer pattern is the only one, also if there
  // is a `ref` in the inner one.
  Tuple(((1, ref x), 3, 4));
  Struct(({.a = ref x}, 3, 4));
}
