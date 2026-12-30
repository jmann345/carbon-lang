// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE

// --- fail_todo_expression_in_parameter.carbon

library "[[@TEST_NAME]]";

fn F(5, unused b: i32) {}
fn G((unused a: i32, 5)) {}
fn H({.a = 5}, unused b: i32) {}

// --- fail_todo_import_expression.carbon

library "[[@TEST_NAME]]";

import library "fail_todo_expression_in_parameter";

fn Call() {
  F(5, 1);
  G((1, 5));
  H({.a = 5}, 1);
}
