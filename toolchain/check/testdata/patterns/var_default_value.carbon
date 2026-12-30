// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/patterns/var_default_value.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/patterns/var_default_value.carbon

// The first name in a `var` pattern says where its storage is. The search for it
// goes through a part that has a default value. A call makes the storage of a
// parameter.

// --- first_part_has_default.carbon

library "[[@TEST_NAME]]";

fn Tuple(var (unused a: i32 = 1, unused b: i32 = 2)) {}
fn Struct(var {unused a: i32 = 1, unused b: i32}) {}
fn Unnamed(var (_: i32 = 1, _: i32 = 2)) {}
fn Nested(var ((unused a: i32, unused b: i32) = (1, 2), unused c: i32 = 3)) {}

fn Call() {
  Tuple((3, 4));
  Struct({.a = 3, .b = 4});
  Unnamed((3, 4));
  Nested(((3, 4), 5));
}

// --- todo_fail_missing_default.carbon

library "[[@TEST_NAME]]";

// TODO: `b` has to have a default value, because `a` before it has one. The
// check doesn't look into a `var` pattern.
fn F(var (unused a: i32 = 1, unused b: i32)) {}

fn Call() {
  F((3, 4));
}

// --- fail_not_a_parameter.carbon

library "[[@TEST_NAME]]";

// CHECK:STDERR:        ╭─┤ fail_not_a_parameter.carbon:[[@LINE+15]]:15
// CHECK:STDERR: ->     │ var (a: i32 = 1, b: i32 = 2) = (3, 4);
// CHECK:STDERR:        ·               ┳
// CHECK:STDERR:        ·               ┗━━┫ error: default values are only supported in parameter lists
// CHECK:STDERR:        ·                  ┃        [PatternDefaultValueNotInParameterList]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
// CHECK:STDERR:        ╭─┤ fail_not_a_parameter.carbon:[[@LINE+8]]:27
// CHECK:STDERR: ->     │ var (a: i32 = 1, b: i32 = 2) = (3, 4);
// CHECK:STDERR:        ·                           ┳
// CHECK:STDERR:        ·                           ┗━━┫ error: default values are only supported in
// CHECK:STDERR:        ·                              ┃        parameter lists
// CHECK:STDERR:        ·                              ┃        [PatternDefaultValueNotInParameterList]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
var (a: i32 = 1, b: i32 = 2) = (3, 4);

fn F() {
  // CHECK:STDERR:        ╭─┤ fail_not_a_parameter.carbon:[[@LINE+17]]:24
  // CHECK:STDERR: ->     │   var (unused c: i32 = 1, unused d: i32 = 2) = (3, 4);
  // CHECK:STDERR:        ·                        ┳
  // CHECK:STDERR:        ·                        ┗━━┫ error: default values are only supported in
  // CHECK:STDERR:        ·                           ┃        parameter lists
  // CHECK:STDERR:        ·                           ┃        [PatternDefaultValueNotInParameterList]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  // CHECK:STDERR:        ╭─┤ fail_not_a_parameter.carbon:[[@LINE+9]]:43
  // CHECK:STDERR: ->     │   var (unused c: i32 = 1, unused d: i32 = 2) = (3, 4);
  // CHECK:STDERR:        ·                                           ┳
  // CHECK:STDERR:        ·                                           ┗━━┫ error: default values are only
  // CHECK:STDERR:        ·                                              ┃        supported in parameter
  // CHECK:STDERR:        ·                                              ┃        lists
  // CHECK:STDERR:        ·                                              ┃        [PatternDefaultValueNotInParameterList]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var (unused c: i32 = 1, unused d: i32 = 2) = (3, 4);
}
