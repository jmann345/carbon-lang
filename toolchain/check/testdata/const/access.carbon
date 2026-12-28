// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/const/access.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/const/access.carbon

// --- const_member_access.carbon
library "[[@TEST_NAME]]";

class C {
  var x: ();
}

fn F(c: const C) {
  c.x;
}

// --- fail_const_member_assign.carbon
library "[[@TEST_NAME]]";

class C {
  var x: ();
}

fn F(c: const C) {
  // CHECK:STDERR:        ╭─┤ fail_const_member_assign.carbon:[[@LINE+6]]:3
  // CHECK:STDERR: ->     │   c.x = ();
  // CHECK:STDERR:        ·   ━┳━
  // CHECK:STDERR:        ·    ┗━━┫ error: expression is not assignable [AssignmentToNonAssignable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  c.x = ();
}

// --- fail_const_ref_member_assign.carbon
library "[[@TEST_NAME]]";

class C {
  var x: ();
}

fn F(ref c: const C) {
  // CHECK:STDERR:        ╭─┤ fail_const_ref_member_assign.carbon:[[@LINE+6]]:3
  // CHECK:STDERR: ->     │   c.x = ();
  // CHECK:STDERR:        ·   ━┳━
  // CHECK:STDERR:        ·    ┗━━┫ error: expression is not assignable [AssignmentToNonAssignable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  c.x = ();
}

// --- const_struct_access.carbon
library "[[@TEST_NAME]]";

alias S = {.a: {.b: i32}, .c: const i32};

fn Read(s: const S) -> i32 { return s.a.b; }
fn Address(s: const S*) -> const i32* { return &s->a.b; }
fn AlreadyConst(s: const S*) -> const i32* { return &s->c; }

// --- fail_const_struct_assign.carbon
library "[[@TEST_NAME]]";

alias S = {.a: {.b: i32}};

fn Assign(ref s: const S, n: i32) {
  // CHECK:STDERR:        ╭─┤ fail_const_struct_assign.carbon:[[@LINE+6]]:3
  // CHECK:STDERR: ->     │   s.a.b = n;
  // CHECK:STDERR:        ·   ━━┳━━
  // CHECK:STDERR:        ·     ┗━━┫ error: expression is not assignable [AssignmentToNonAssignable]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  s.a.b = n;
}

// --- fail_const_struct_address.carbon
library "[[@TEST_NAME]]";

alias S = {.a: i32};

// CHECK:STDERR:        ╭─┤ fail_const_struct_address.carbon:[[@LINE+9]]:35
// CHECK:STDERR: ->     │ fn Address(s: const S*) -> i32* { return &s->a; }
// CHECK:STDERR:        ·                                   ┳━━━━━━━━━━━━
// CHECK:STDERR:        ·                                   ┗━━┫ error: cannot implicitly convert
// CHECK:STDERR:        ·                                      ┃        expression of type `const i32*` to
// CHECK:STDERR:        ·                                      ┃        `i32*`
// CHECK:STDERR:        ·                                      ┃        [ConversionFailure]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Address(s: const S*) -> i32* { return &s->a; }

// --- fail_const_struct_name.carbon
library "[[@TEST_NAME]]";

alias S = {.a: i32};

// CHECK:STDERR:        ╭─┤ fail_const_struct_name.carbon:[[@LINE+8]]:37
// CHECK:STDERR: ->     │ fn Read(s: const S) -> i32 { return s.missing; }
// CHECK:STDERR:        ·                                     ┳━━━━━━━━
// CHECK:STDERR:        ·                                     ┗━━┫ error: type `const S` does not have a
// CHECK:STDERR:        ·                                        ┃        member `missing`
// CHECK:STDERR:        ·                                        ┃        [QualifiedExprNameNotFound]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
fn Read(s: const S) -> i32 { return s.missing; }
