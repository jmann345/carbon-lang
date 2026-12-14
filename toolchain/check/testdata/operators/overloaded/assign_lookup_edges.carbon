// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/operators/overloaded/assign_lookup_edges.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/operators/overloaded/assign_lookup_edges.carbon

// --- lhs.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
}

// --- rhs.carbon

library "[[@TEST_NAME]]";

import library "lhs";

class D {}

// The impl is in the library of the right-hand type, not of `C`.
impl C as Core.AssignWith(D) {
  fn Op(ref self, unused other: D) { self.n = 0; }
}

// --- middle.carbon

library "[[@TEST_NAME]]";

import library "rhs";

fn MakeD() -> D { return {}; }

// --- indirect_import.carbon

library "[[@TEST_NAME]]";

import library "lhs";
import library "middle";

// `D` and the impl are reachable only through the return type of `MakeD`.
fn F(ref c: C) {
  //@dump-sem-ir-begin
  c = MakeD();
  //@dump-sem-ir-end
}

// --- box.carbon

library "[[@TEST_NAME]]";

class Box(T: type) {
  var v: T;
}

impl forall [T: Core.Copy] Box(T) as Core.AssignWith(Box(T)) {
  fn Op(ref self, other: Box(T)) { self.v = other.v; }
}

// --- nested_generic.carbon

library "[[@TEST_NAME]]";

import library "box";

fn AssignBox[T: Core.Copy](ref dst: Box(T), src: Box(T)) {
  //@dump-sem-ir-begin
  dst = src;
  //@dump-sem-ir-end
}

fn G(ref a: Box(i32), b: Box(i32)) {
  AssignBox(ref a, b);
  //@dump-sem-ir-begin
  a = b;
  //@dump-sem-ir-end
}

// --- fail_generic_impl_requirement_not_met.carbon

library "[[@TEST_NAME]]";

import library "box";

// `T` is not known to be `Core.Copy`, so the impl for `Box(T)` does not apply.
fn AssignAnyBox[T: type](ref dst: Box(T), src: Box(T)) {
  dst = src;
}

// --- fail_specialized_after_assignment.carbon

library "[[@TEST_NAME]]";

class W(U: type) {
  var n: i32;
}

impl forall [U: type] W(U) as Core.AssignWith(W(U)) {
  fn Op(ref self, unused other: W(U)) { self.n = 0; }
}

fn F(ref a: W(()), b: W(())) {
  a = b;
}

impl W(()) as Core.AssignWith(W(())) {
  fn Op(ref self, unused other: W(())) { self.n = 1; }
}

// --- fail_impl_missing_op.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
}

impl C as Core.AssignWith(C) {}

fn F(ref a: C, b: C) {
  a = b;
}
