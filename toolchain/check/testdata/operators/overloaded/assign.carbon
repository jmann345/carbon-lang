// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/overloaded/assign.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/overloaded/assign.carbon

// --- types.carbon

library "[[@TEST_NAME]]";

class D {}

class C {
  var n: i32;
}

impl C as Core.AssignWith(C) {
  fn Op(ref self, other: C) { self.n = other.n; }
}

impl C as Core.AssignWith(D) {
  fn Op(ref self, unused other: D) { self.n = 0; }
}

// A class with no `Core.AssignWith` impl.
class Plain {
  var n: i32;
}

// --- same_type.carbon

library "[[@TEST_NAME]]";

import library "types";

fn F(a: C*, b: C) {
  //@dump-sem-ir-begin
  *a = b;
  //@dump-sem-ir-end
}

// --- other_type.carbon

library "[[@TEST_NAME]]";

import library "types";

fn F(ref a: C, d: D) {
  //@dump-sem-ir-begin
  a = d;
  //@dump-sem-ir-end
}

// --- checked_generic.carbon

library "[[@TEST_NAME]]";

import library "types";

fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  //@dump-sem-ir-begin
  dst = src;
  //@dump-sem-ir-end
}

fn AssignFrom[U: type, T: Core.AssignWith(U)](ref dst: T, src: U) {
  dst = src;
}

fn G(ref a: C, b: C, d: D) {
  AssignSame(ref a, b);
  AssignFrom(ref a, d);
}

// --- no_impl_assigns_directly.carbon

library "[[@TEST_NAME]]";

import library "types";

fn F(ref p: Plain, ref n: i32, ref t: (i32, i32)) {
  //@dump-sem-ir-begin
  p = {.n = 1};
  n = 2;
  t = (3, 4);
  //@dump-sem-ir-end
}

// --- impl_for_other_type_only.carbon

library "[[@TEST_NAME]]";

import library "types";

class E {
  var n: i32;
}

impl E as Core.AssignWith(D) {
  fn Op(ref self, unused other: D) { self.n = 0; }
}

// `E` implements `AssignWith(D)` only, so a struct literal still initializes it
// directly.
fn F(ref e: E, d: D) {
  //@dump-sem-ir-begin
  e = {.n = 1};
  e = d;
  //@dump-sem-ir-end
}

// --- fail_not_assignable.carbon

library "[[@TEST_NAME]]";

import library "types";

fn F(a: C, b: C) {
  a = b;
}

// --- fail_no_impl_for_right_hand_type.carbon

library "[[@TEST_NAME]]";

import library "types";

class X {}

fn F(ref a: C, x: X) {
  a = x;
}

// --- fail_todo_builtin_type_does_not_impl_assign.carbon

library "[[@TEST_NAME]]";

fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  dst = src;
}

// TODO: The design provides impls for built-in types, so this call is valid.
fn F(ref n: i32) {
  AssignSame(ref n, 1 as i32);
}
