// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/array.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/return/fail_array_element_of_local.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/return/fail_array_element_of_local.carbon

// An element of a local array ends when the function returns, like the array,
// so a `-> ref` or `-> val` result of a class can't refer to it.

// --- fail_ref.carbon
library "[[@TEST_NAME]]";

class C { var a: i32; }

fn F() -> ref C {
  var arr: array(C, 2) = ({.a = 1}, {.a = 2});
  // CHECK:STDERR:        ╭─┤ fail_ref.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return arr[1];
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned reference refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnRefOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return arr[1];
}

// --- fail_val.carbon
library "[[@TEST_NAME]]";

class C { var a: i32; }
class D { var arr: array(C, 2); }

fn F() -> val C {
  var arr: array(C, 2) = ({.a = 1}, {.a = 2});
  // CHECK:STDERR:        ╭─┤ fail_val.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return arr[0];
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned value refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnValueOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return arr[0];
}

fn G() -> val C {
  var d: D = {.arr = ({.a = 1}, {.a = 2})};
  // CHECK:STDERR:        ╭─┤ fail_val.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return d.arr[1];
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned value refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnValueOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return d.arr[1];
}

// --- outlives_call.carbon
library "[[@TEST_NAME]]";

class C { var a: i32; }

var garr: array(C, 2) = ({.a = 1}, {.a = 2});

fn RefOfRefParam(ref arr: array(C, 2)) -> ref C { return arr[0]; }
fn RefOfGlobal() -> ref C { return garr[1]; }
fn ValOfRefParam(ref arr: array(C, 2)) -> val C { return arr[0]; }
fn ValOfGlobal() -> val C { return garr[1]; }
// An element of a value parameter is reached through `ValueAsRef`.
fn ValOfValParam(arr: array(C, 2)) -> val C { return arr[0]; }
