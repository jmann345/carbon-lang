// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/function/call/fail_incomplete_var_param.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/function/call/fail_incomplete_var_param.carbon

// The declaration of a function can have a parameter of an incomplete type, but
// a call has to initialize it.

// --- fail_call_with_incomplete_var.carbon

library "[[@TEST_NAME]]";

class Incomplete;

// CHECK:STDERR:        ╭─┤ fail_call_with_incomplete_var.carbon:[[@LINE+32]]:8
// CHECK:STDERR:        │ class Incomplete;
// CHECK:STDERR:        ·       ─────┬────
// CHECK:STDERR:        ·            ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Var(var a: Incomplete, b: i32);
// CHECK:STDERR:        ·        ━┳━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·         ┗━━┫ error: initializing `var` parameter of incomplete type `Incomplete`
// CHECK:STDERR:        ·         │  ┃        [IncompleteTypeInVarParam]
// CHECK:STDERR:        ·         ╰────┤ initializing function parameter [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   Var(*p, 1);
// CHECK:STDERR:        ·       ─┬
// CHECK:STDERR:        ·        ╰──┤ argument passed here [InCallArgForVarParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_call_with_incomplete_var.carbon:[[@LINE+16]]:8
// CHECK:STDERR:        │ class Incomplete;
// CHECK:STDERR:        ·       ─────┬────
// CHECK:STDERR:        ·            ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Var(var a: Incomplete, b: i32);
// CHECK:STDERR:        ·        ━┳━━━━━━━━━━━━━━━
// CHECK:STDERR:        ·         ┗━━┫ error: initializing `var` parameter of incomplete type `Incomplete`
// CHECK:STDERR:        ·         │  ┃        [IncompleteTypeInVarParam]
// CHECK:STDERR:        ·         ╰────┤ initializing function parameter [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   Var({}, 1);
// CHECK:STDERR:        ·       ─┬
// CHECK:STDERR:        ·        ╰──┤ argument passed here [InCallArgForVarParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Var(var a: Incomplete, b: i32);
fn Value(a: Incomplete, b: i32);

fn Call(p: Incomplete*) {
  Var(*p, 1);
  Var({}, 1);
  // CHECK:STDERR:        ╭─┤ fail_call_with_incomplete_var.carbon:[[@LINE+15]]:9
  // CHECK:STDERR:        │ class Incomplete;
  // CHECK:STDERR:        ·       ─────┬────
  // CHECK:STDERR:        ·            ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR:        │ fn Value(a: Incomplete, b: i32);
  // CHECK:STDERR:        ·          ──────┬──────
  // CHECK:STDERR:        ·                ╰──┤ initializing function parameter [InCallToFunctionParam]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   Value({}, 1);
  // CHECK:STDERR:        ·         ━┳
  // CHECK:STDERR:        ·          ┗━━┫ error: forming value of incomplete type `Incomplete`
  // CHECK:STDERR:        ·             ┃        [IncompleteTypeInValueConversion]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  Value({}, 1);
}

// --- fail_call_with_incomplete_part.carbon

library "[[@TEST_NAME]]";

class Incomplete;

// CHECK:STDERR:        ╭─┤ fail_call_with_incomplete_part.carbon:[[@LINE+17]]:11
// CHECK:STDERR:        │ class Incomplete;
// CHECK:STDERR:        ·       ─────┬────
// CHECK:STDERR:        ·            ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Tuple((var a: Incomplete, b: i32));
// CHECK:STDERR:        ·          ─┳━━━━━━━━━━━━━━━━─────────
// CHECK:STDERR:        ·           ┗━━┫ error: initializing `var` parameter of incomplete type
// CHECK:STDERR:        ·           │  ┃        `Incomplete`
// CHECK:STDERR:        ·           │  ┃        [IncompleteTypeInVarParam]
// CHECK:STDERR:        ·           ╰────┤ initializing function parameter [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   Tuple((*p, 1));
// CHECK:STDERR:        ·          ─┬
// CHECK:STDERR:        ·           ╰──┤ argument passed here [InCallArgForVarParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Tuple((var a: Incomplete, b: i32));
// CHECK:STDERR:        ╭─┤ fail_call_with_incomplete_part.carbon:[[@LINE+17]]:17
// CHECK:STDERR:        │ class Incomplete;
// CHECK:STDERR:        ·       ─────┬────
// CHECK:STDERR:        ·            ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Struct({.a = var a: Incomplete, .b = b: i32});
// CHECK:STDERR:        ·           ──────┳━━━━━━━━━━━━━━━━──────────────
// CHECK:STDERR:        ·                 ┗━━┫ error: initializing `var` parameter of incomplete type
// CHECK:STDERR:        ·                 │  ┃        `Incomplete`
// CHECK:STDERR:        ·                 │  ┃        [IncompleteTypeInVarParam]
// CHECK:STDERR:        ·                 ╰────┤ initializing function parameter [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   Struct({.b = 1, .a = *p});
// CHECK:STDERR:        ·                        ─┬
// CHECK:STDERR:        ·                         ╰──┤ argument passed here [InCallArgForVarParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Struct({.a = var a: Incomplete, .b = b: i32});
// CHECK:STDERR:        ╭─┤ fail_call_with_incomplete_part.carbon:[[@LINE+18]]:23
// CHECK:STDERR:        │ class Incomplete;
// CHECK:STDERR:        ·       ─────┬────
// CHECK:STDERR:        ·            ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Nested({.a = {.b = var b: Incomplete}, .c = (c: i32,)});
// CHECK:STDERR:        ·           ────────────┳━━━━━━━━━━━━━━━━──────────────────
// CHECK:STDERR:        ·                       ┗━━┫ error: initializing `var` parameter of incomplete
// CHECK:STDERR:        ·                       │  ┃        type `Incomplete`
// CHECK:STDERR:        ·                       │  ┃        [IncompleteTypeInVarParam]
// CHECK:STDERR:        ·                       ╰────┤ initializing function parameter
// CHECK:STDERR:        ·                            │ [InCallToFunctionParam]
// CHECK:STDERR:        ┆
// CHECK:STDERR:        │   Nested({.c = (1,), .a = {.b = 1}});
// CHECK:STDERR:        ·                                 ┬
// CHECK:STDERR:        ·                                 ╰──┤ argument passed here [InCallArgForVarParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Nested({.a = {.b = var b: Incomplete}, .c = (c: i32,)});

fn Call(p: Incomplete*) {
  Tuple((*p, 1));
  Struct({.b = 1, .a = *p});
  Nested({.c = (1,), .a = {.b = 1}});
}
