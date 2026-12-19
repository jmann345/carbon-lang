// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/deduce_class_args_probe.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/deduce_class_args_probe.carbon

// --- two_params.carbon
library "[[@TEST_NAME]]";

class Pair(A: type, B: type) {
  var a: A;
  var b: B;
}

fn Second[template A: type, template B: type](p: Pair(A, B)) -> B {
  return p.b;
}

fn Use(p: Pair(bool, i32)) -> i32 {
  return Second(p);
}

// --- nested.carbon
library "[[@TEST_NAME]]";

class Holder(T: type) {
  var item: T;
}

fn Inner[template T: type](h: Holder(Holder(T))) -> T {
  return h.item.item;
}

fn Use(h: Holder(Holder(i32))) -> i32 {
  return Inner(h);
}

// --- mixed_checked_template.carbon
library "[[@TEST_NAME]]";

class Pair(A: type, B: type) {
  var a: A;
  var b: B;
}

fn First[A: Core.Copy, template B: type](p: Pair(A, B)) -> A {
  return p.a;
}

fn Use(p: Pair(i32, bool)) -> i32 {
  return First(p);
}

// --- fail_other_class.carbon
library "[[@TEST_NAME]]";

class Holder(T: type) {
  var item: T;
}

class Other(T: type) {
  var item: T;
}

fn Get[template T: type](h: Holder(T)) -> T {
  return h.item;
}

fn Use(o: Other(i32)) -> i32 {
  return Get(o);
}

// --- fail_conflict.carbon
library "[[@TEST_NAME]]";

class Holder(T: type) {
  var item: T;
}

fn Both[template T: type](a: Holder(T), b: Holder(T)) -> T {
  return a.item;
}

fn Use(a: Holder(i32), b: Holder(bool)) -> i32 {
  return Both(a, b);
}

// --- fail_non_class_arg.carbon
library "[[@TEST_NAME]]";

class Holder(T: type) {
  var item: T;
}

fn Get[template T: type](h: Holder(T)) -> T {
  return h.item;
}

fn Use() -> i32 {
  return Get(1);
}

// --- nested_in_generic_class.carbon
library "[[@TEST_NAME]]";

class Outer(U: type) {
  class Inner(T: type) {
    var item: T;
  }
}

fn Get[template T: type](h: Outer(bool).Inner(T)) -> T {
  return h.item;
}

fn Use(h: Outer(bool).Inner(i32)) -> i32 {
  return Get(h);
}

// --- fail_nested_in_generic_class_wrong_outer.carbon
library "[[@TEST_NAME]]";

class Outer(U: type) {
  class Inner(T: type) {
    var item: T;
  }
}

fn Get[template T: type](h: Outer(bool).Inner(T)) -> T {
  return h.item;
}

fn Use(h: Outer(i32).Inner(i32)) -> i32 {
  return Get(h);
}

// --- template_class_param.carbon
library "[[@TEST_NAME]]";

class TBox(template T: type) {
  var item: T;
}

fn Get[template T: type](h: TBox(T)*) -> T {
  return h->item;
}

fn Use(h: TBox(i32)*) -> i32 {
  return Get(h);
}

// --- core_int.carbon
library "[[@TEST_NAME]]";

fn Bits[template N: Core.IntLiteral()](unused x: Core.Int(N)) -> i32 {
  return 1;
}

fn Use(x: i32) -> i32 {
  return Bits(x);
}
