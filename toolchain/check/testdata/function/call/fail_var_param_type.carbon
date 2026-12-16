// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
// EXTRA-ARGS: --dump-sem-ir-ranges=only
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/function/call/fail_var_param_type.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/function/call/fail_var_param_type.carbon

// CHECK:STDERR:        ╭─┤ fail_var_param_type.carbon:[[@LINE+16]]:13
// CHECK:STDERR: ->     │ fn G(unused var a: i32) {}
// CHECK:STDERR:        ·             ┳━━━━━━━━━
// CHECK:STDERR:        ·             ┗━━┫ error: cannot implicitly convert expression of type
// CHECK:STDERR:        ·             │  ┃        `Core.FloatLiteral` to `i32`
// CHECK:STDERR:        ·             │  ┃        [ConversionFailure]
// CHECK:STDERR:        ·             ╰────┤ initializing function parameter [InCallToFunctionParam]
// CHECK:STDERR:        ·             ╰──────┤ type `Core.FloatLiteral` does not implement interface
// CHECK:STDERR:        ·                    │ `Core.ImplicitAs(i32)`
// CHECK:STDERR:        ·                    │ [MissingImplInMemberAccessInContext]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   G(1.0);
// CHECK:STDERR:        ·     ─┬─
// CHECK:STDERR:        ·      ╰──┤ argument passed here [InCallArgForVarParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn G(unused var a: i32) {}

fn F() {
  // A `var` parameter is initialized at the parameter's location, so a note
  // marks the argument.
  G(1.0);
}

