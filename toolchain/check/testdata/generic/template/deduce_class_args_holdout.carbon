// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/deduce_class_args_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/deduce_class_args_holdout.carbon

// --- checked_caller.carbon
library "[[@TEST_NAME]]";

class Holder(T: type) {
  var item: T;
}

fn Get[template T: type](h: Holder(T)) -> T {
  return h.item;
}

fn Checked[U: Core.Copy](h: Holder(U)) -> U {
  return Get(h);
}

fn Use(h: Holder(i32)) -> i32 {
  return Checked(h);
}

// --- template_caller.carbon
library "[[@TEST_NAME]]";

class Holder(T: type) {
  var item: T;
}

fn Get[template T: type](h: Holder(T)) -> T {
  return h.item;
}

fn Outer[template U: type](h: Holder(Holder(U))) -> U {
  return Get(h.item);
}

fn Use(h: Holder(Holder(i32))) -> i32 {
  return Outer(h);
}

// --- fail_error_in_param_call.carbon
library "[[@TEST_NAME]]";

class Pair(A: type, B: type) {
  var a: A;
  var b: B;
}

fn First[template A: type](p: Pair(A, Undeclared)) -> A {
  return p.a;
}

fn Use(p: Pair(i32, bool)) -> i32 {
  return First(p);
}

// --- impl_forall_facet_type_self.carbon
library "[[@TEST_NAME]]";

interface J(T: type) {}

interface K {
  fn Val() -> i32;
}

impl forall [template T: type] J(T) as K {
  fn Val() -> i32 { return 7; }
}

fn Use() -> i32 {
  return J(i32).(K.Val)();
}

// --- impl_forall_facet_type_self_checked.carbon
library "[[@TEST_NAME]]";

interface J(T: type) {}

interface K {
  fn Val() -> i32;
}

impl forall [T: type] J(T) as K {
  fn Val() -> i32 { return 7; }
}

fn Use() -> i32 {
  return J(i32).(K.Val)();
}
