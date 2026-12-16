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
    // CHECK:STDERR:        ╭─┤ fail_thunk_into_var_param.carbon:[[@LINE+40]]:22
    // CHECK:STDERR:        │ interface J { fn F(self: bool, b: bool) -> bool; }
    // CHECK:STDERR:        ·               ─┬────────────────────────────────
    // CHECK:STDERR:        ·                ╰──┤ while building thunk to match the signature of this function
    // CHECK:STDERR:        ·                   │ [ThunkSignature]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR: ->     │     fn F(self: bool, var b: Self) -> bool;
    // CHECK:STDERR:        ·     ─────────────────┳━━━━━━━━━━──────────
    // CHECK:STDERR:        ·                      ┗━━┫ error: cannot implicitly convert expression of type
    // CHECK:STDERR:        ·                      │  ┃        `bool` to `C`
    // CHECK:STDERR:        ·                      │  ┃        [ConversionFailure]
    // CHECK:STDERR:        ·                      ╰────┤ argument passed here [InCallArgForVarParam]
    // CHECK:STDERR:        ·                      ╰──────┤ initializing function parameter
    // CHECK:STDERR:        ·                      │      │ [InCallToFunctionParam]
    // CHECK:STDERR:        ·                      ╰────────┤ type `bool` does not implement interface
    // CHECK:STDERR:        ·                               │ `Core.ImplicitAs(C)`
    // CHECK:STDERR:        ·                               │ [MissingImplInMemberAccessInContext]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    // CHECK:STDERR: ->     ╭─┤ fail_imported_var_param.carbon
    // CHECK:STDERR:        · ┗━━┫ error: cannot implicitly convert expression of type `Core.FloatLiteral` to
    // CHECK:STDERR:        ·    ┃        `i32`
    // CHECK:STDERR:        ·    ┃        [ConversionFailure]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR:        │   TakeVar(1.0);
    // CHECK:STDERR:        ·           ─┬─
    // CHECK:STDERR:        ·            ╰──┤ argument passed here [InCallArgForVarParam]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR:        ├─┤ fail_imported_var_param.carbon
    // CHECK:STDERR:        · ╰──┤ type `Core.FloatLiteral` does not implement interface
    // CHECK:STDERR:        ·    │ `Core.ImplicitAs(i32)`
    // CHECK:STDERR:        ·    │ [MissingImplInMemberAccessInContext]
    // CHECK:STDERR:        ┆
    // CHECK:STDERR:        ├─┤ var_param_lib.carbon
    // CHECK:STDERR:        │ fn TakeVar(unused var a: i32) {}
    // CHECK:STDERR:        ·                   ─────┬────
    // CHECK:STDERR:        ·                        ╰──┤ initializing function parameter
    // CHECK:STDERR:        ·                           │ [InCallToFunctionParam]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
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
  // CHECK:STDERR:        ╭─┤ fail_error_argument_to_var_param.carbon:[[@LINE+6]]:5
  // CHECK:STDERR: ->     │   G(undeclared);
  // CHECK:STDERR:        ·     ━━━━━┳━━━━
  // CHECK:STDERR:        ·          ┗━━┫ error: name `undeclared` not found [NameNotFound]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  G(undeclared);
}
