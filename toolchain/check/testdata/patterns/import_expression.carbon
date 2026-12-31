// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/patterns/import_expression.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/patterns/import_expression.carbon

// --- fail_todo_expression_in_parameter.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_todo_expression_in_parameter.carbon:[[@LINE+6]]:6
// CHECK:STDERR: ->     │ fn F(5, unused b: i32) {}
// CHECK:STDERR:        ·      ┳
// CHECK:STDERR:        ·      ┗━━┫ error: semantics TODO: `expression pattern` [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn F(5, unused b: i32) {}
// CHECK:STDERR:        ╭─┤ fail_todo_expression_in_parameter.carbon:[[@LINE+7]]:22
// CHECK:STDERR: ->     │ fn G((unused a: i32, 5)) {}
// CHECK:STDERR:        ·                      ┳
// CHECK:STDERR:        ·                      ┗━━┫ error: semantics TODO: `expression pattern`
// CHECK:STDERR:        ·                         ┃        [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn G((unused a: i32, 5)) {}
// CHECK:STDERR:        ╭─┤ fail_todo_expression_in_parameter.carbon:[[@LINE+32]]:12
// CHECK:STDERR: ->     │ fn H({.a = 5}, unused b: i32) {}
// CHECK:STDERR:        ·            ┳
// CHECK:STDERR:        ·            ┗━━┫ error: semantics TODO: `expression pattern` [SemanticsTodo]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_import_expression.carbon [InImport]
// CHECK:STDERR:        ├─┤ fail_todo_expression_in_parameter.carbon:[[@LINE-16]]:6
// CHECK:STDERR: ->     │ fn F(5, unused b: i32) {}
// CHECK:STDERR:        ·      ┳
// CHECK:STDERR:        ·      ┗━━┫ error: semantics TODO: `expression pattern` [SemanticsTodo]
// CHECK:STDERR:        ·      ╰────┤ initializing function parameter [InCallToFunctionParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_import_expression.carbon [InImport]
// CHECK:STDERR:        ├─┤ fail_todo_expression_in_parameter.carbon:[[@LINE-16]]:22
// CHECK:STDERR: ->     │ fn G((unused a: i32, 5)) {}
// CHECK:STDERR:        ·      ─────────┬──────┳─
// CHECK:STDERR:        ·               │      ┗━━┫ error: semantics TODO: `expression pattern`
// CHECK:STDERR:        ·               │         ┃        [SemanticsTodo]
// CHECK:STDERR:        ·               ╰───────────┤ initializing function parameter
// CHECK:STDERR:        ·                           │ [InCallToFunctionParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╷ ╭── imported from: fail_todo_import_expression.carbon [InImport]
// CHECK:STDERR:        ├─┤ fail_todo_expression_in_parameter.carbon:[[@LINE+7]]:12
// CHECK:STDERR: ->     │ fn H({.a = 5}, unused b: i32) {}
// CHECK:STDERR:        ·      ────┬─┳─
// CHECK:STDERR:        ·          │ ┗━━┫ error: semantics TODO: `expression pattern` [SemanticsTodo]
// CHECK:STDERR:        ·          ╰──────┤ initializing function parameter [InCallToFunctionParam]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn H({.a = 5}, unused b: i32) {}

// --- fail_todo_import_expression.carbon

library "[[@TEST_NAME]]";

import library "expression_in_parameter";

fn Call() {
  F(5, 1);
  G((1, 5));
  H({.a = 5}, 1);
}
