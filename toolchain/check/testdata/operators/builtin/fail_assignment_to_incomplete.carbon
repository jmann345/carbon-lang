// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/builtin/fail_assignment_to_incomplete.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/builtin/fail_assignment_to_incomplete.carbon

// --- fail_assign.carbon

library "[[@TEST_NAME]]";

class Incomplete;

fn Assign(p: Incomplete*) {
  // CHECK:STDERR:        ╭─┤ fail_assign.carbon:[[@LINE+11]]:3
  // CHECK:STDERR:        │ class Incomplete;
  // CHECK:STDERR:        ·       ─────┬────
  // CHECK:STDERR:        ·            ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   *p = *p;
  // CHECK:STDERR:        ·   ━━━┳━━━
  // CHECK:STDERR:        ·      ┗━━┫ error: invalid use of incomplete type `Incomplete`
  // CHECK:STDERR:        ·         ┃        [IncompleteTypeInConversion]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  *p = *p;
  // CHECK:STDERR:        ╭─┤ fail_assign.carbon:[[@LINE+11]]:3
  // CHECK:STDERR:        │ class Incomplete;
  // CHECK:STDERR:        ·       ─────┬────
  // CHECK:STDERR:        ·            ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
  // CHECK:STDERR:        ┆
  // CHECK:STDERR: ->     │   *p = {};
  // CHECK:STDERR:        ·   ━━━┳━━━
  // CHECK:STDERR:        ·      ┗━━┫ error: invalid use of incomplete type `Incomplete`
  // CHECK:STDERR:        ·         ┃        [IncompleteTypeInConversion]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  *p = {};
}

// --- fail_assign_in_template.carbon

library "[[@TEST_NAME]]";

class Incomplete;

// CHECK:STDERR:        ╭─┤ fail_assign_in_template.carbon:[[@LINE+17]]:38
// CHECK:STDERR:        │ class Incomplete;
// CHECK:STDERR:        ·       ─────┬────
// CHECK:STDERR:        ·            ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Assign[template T: type](p: T*) { *p = *p; }
// CHECK:STDERR:        ·                                      ┳━━━━━━
// CHECK:STDERR:        ·                                      ┗━━┫ error: invalid use of incomplete type
// CHECK:STDERR:        ·                                         ┃        `Incomplete`
// CHECK:STDERR:        ·                                         ┃        [IncompleteTypeInConversion]
// CHECK:STDERR:        │
// CHECK:STDERR:        │ fn Call(p: Incomplete*) { Assign(p); }
// CHECK:STDERR:        ·                           ─┬────
// CHECK:STDERR:        ·                            ╰──┤ in monomorphization of `Assign(Incomplete)` here
// CHECK:STDERR:        ·                               │ [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Assign[template T: type](p: T*) { *p = *p; }

fn Call(p: Incomplete*) { Assign(p); }

// --- fail_assign_var_parameter.carbon

library "[[@TEST_NAME]]";

class Incomplete;

// CHECK:STDERR:        ╭─┤ fail_assign_var_parameter.carbon:[[@LINE+53]]:35
// CHECK:STDERR:        │ class Incomplete;
// CHECK:STDERR:        ·       ─────┬────
// CHECK:STDERR:        ·            ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Assign[template T: type]({.a = var a: T, .b = unused b: i32}) { a = a; }
// CHECK:STDERR:        ·                             ──────┳━━━━━━━─────────────────────
// CHECK:STDERR:        ·                                   ┗━━┫ error: initializing `var` parameter of
// CHECK:STDERR:        ·                                   │  ┃        incomplete type `Incomplete`
// CHECK:STDERR:        ·                                   │  ┃        [IncompleteTypeInVarParam]
// CHECK:STDERR:        ·                                   ╰────┤ initializing function parameter
// CHECK:STDERR:        ·                                        │ [InCallToFunctionParam]
// CHECK:STDERR:        │
// CHECK:STDERR:        │ fn Call(p: Incomplete*) { Assign({.a = *p, .b = 1}); }
// CHECK:STDERR:        ·                                        ─┬
// CHECK:STDERR:        ·                                         ╰──┤ argument passed here
// CHECK:STDERR:        ·                                            │ [InCallArgForVarParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_assign_var_parameter.carbon:[[@LINE+34]]:35
// CHECK:STDERR:        │ class Incomplete;
// CHECK:STDERR:        ·       ─────┬────
// CHECK:STDERR:        ·            ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Assign[template T: type]({.a = var a: T, .b = unused b: i32}) { a = a; }
// CHECK:STDERR:        ·                                   ┳━━━━━━━
// CHECK:STDERR:        ·                                   ┗━━┫ error: `T` evaluates to incomplete type
// CHECK:STDERR:        ·                                      ┃        `Incomplete`
// CHECK:STDERR:        ·                                      ┃        [IncompleteTypeInMonomorphization]
// CHECK:STDERR:        │
// CHECK:STDERR:        │ fn Call(p: Incomplete*) { Assign({.a = *p, .b = 1}); }
// CHECK:STDERR:        ·                           ─┬────
// CHECK:STDERR:        ·                            ╰──┤ in monomorphization of `Assign(Incomplete)` here
// CHECK:STDERR:        ·                               │ [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_assign_var_parameter.carbon:[[@LINE+17]]:68
// CHECK:STDERR:        │ class Incomplete;
// CHECK:STDERR:        ·       ─────┬────
// CHECK:STDERR:        ·            ╰──┤ class was forward declared here [ClassForwardDeclaredHere]
// CHECK:STDERR:        ┆
// CHECK:STDERR: ->     │ fn Assign[template T: type]({.a = var a: T, .b = unused b: i32}) { a = a; }
// CHECK:STDERR:        ·                                                                    ━━┳━━
// CHECK:STDERR:        · ┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
// CHECK:STDERR:        · ┃ error: invalid use of incomplete type `Incomplete`
// CHECK:STDERR:        · ┃        [IncompleteTypeInConversion]
// CHECK:STDERR:        │
// CHECK:STDERR:        │ fn Call(p: Incomplete*) { Assign({.a = *p, .b = 1}); }
// CHECK:STDERR:        ·                           ─┬────
// CHECK:STDERR:        ·                            ╰──┤ in monomorphization of `Assign(Incomplete)` here
// CHECK:STDERR:        ·                               │ [ResolvingSpecificHere]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Assign[template T: type]({.a = var a: T, .b = unused b: i32}) { a = a; }

fn Call(p: Incomplete*) { Assign({.a = *p, .b = 1}); }
