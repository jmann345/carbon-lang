// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/return/fail_ref_form_local.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/return/fail_ref_form_local.carbon

// A `-> ref` result is the address of the object, so it can't refer to an
// object that ends when the function returns (proposal #5434, "`ref` and `val`
// returns" and "`bound` parameters").

// --- fail_local.carbon
library "[[@TEST_NAME]]";

fn F() -> ref i32 {
  var n: i32 = 1;
  // CHECK:STDERR:        ╭─┤ fail_local.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return n;
  // CHECK:STDERR:        ·   ┳━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned reference refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnRefOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return n;
}

// --- fail_member_of_local.carbon
library "[[@TEST_NAME]]";

class C { var a: i32; }
class D { var c: C; }

fn F() -> ref C {
  var d: D = {.c = {.a = 1}};
  // CHECK:STDERR:        ╭─┤ fail_member_of_local.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return d.c;
  // CHECK:STDERR:        ·   ┳━━━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned reference refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnRefOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return d.c;
}

// --- fail_ref_binding_of_local.carbon
library "[[@TEST_NAME]]";

class C { var a: i32; }

fn F() -> ref C {
  var c: C = {.a = 1};
  let ref r: C = c;
  // CHECK:STDERR:        ╭─┤ fail_ref_binding_of_local.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return r;
  // CHECK:STDERR:        ·   ┳━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned reference refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnRefOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return r;
}

// --- fail_symbolic_type.carbon
library "[[@TEST_NAME]]";

fn Gen[T: Core.Copy & Core.Destroy](p: T*) -> ref T {
  var x: T = *p;
  // CHECK:STDERR:        ╭─┤ fail_symbolic_type.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return x;
  // CHECK:STDERR:        ·   ┳━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: returned reference refers to a local object that ends when the
  // CHECK:STDERR:        ·      ┃        function returns
  // CHECK:STDERR:        ·      ┃        [ReturnRefOfLocal]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return x;
}

// --- fail_deduced.carbon
library "[[@TEST_NAME]]";

fn RefAuto() -> ref auto {
  var n: i32 = 1;
  // CHECK:STDERR:        ╭─┤ fail_deduced.carbon:[[@LINE+9]]:3
  // CHECK:STDERR: ->     │   return n;
  // CHECK:STDERR:        ·   ━━━━┳━━┯━
  // CHECK:STDERR:        ·       ┗━━━━━┫ error: returned reference refers to a local object that ends when
  // CHECK:STDERR:        ·          │  ┃        the function returns
  // CHECK:STDERR:        ·          │  ┃        [ReturnRefOfLocal]
  // CHECK:STDERR:        ·          ╰────┤ return type deduced as `i32` [ReturnTypeDeducedAs]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return n;
}

// --- todo_fail_var_param.carbon
library "[[@TEST_NAME]]";

// TODO: Reject this. A `var` parameter's storage ends when the function
// returns, but by now it looks the same as a `ref` parameter's.
fn F(var n: i32) -> ref i32 {
  return n;
}

// --- outlives_call.carbon
library "[[@TEST_NAME]]";

class C { var a: i32; }
class D { var c: C; }

var g: C = {.a = 1};

fn Global() -> ref C { return g; }
fn Deref(p: C*) -> ref C { return *p; }
fn RefParam(ref d: D) -> ref C { return d.c; }
fn Forward(ref d: D) -> ref C { return RefParam(ref d); }
