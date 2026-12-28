// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/class/partial/value.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/class/partial/value.carbon

// --- virtual.carbon
library "[[@TEST_NAME]]";

// A returned `partial` object of a class with a vptr becomes a value of the
// class, as an argument and in a `let`.
base class Shape {
  var sides: i32;
  fn Make() -> partial Self { return {.sides = 3}; }
  virtual fn Sides(self) -> i32 { return self.sides; }
}

fn Use(unused s: Shape) {}

fn Run() {
  Use(Shape.Make());
  let unused s: Shape = Shape.Make();
}

// --- adapter.carbon
library "[[@TEST_NAME]]";

// A class that adapts `i32` has no vptr and no in-place initializer, so
// removing `partial` changes nothing.
base class A {
  adapt i32;
  fn Make() -> partial Self;
}

fn Use(unused a: A) {}

fn Run() {
  Use(A.Make());
  let unused a: A = A.Make();
}

// --- aggregate.carbon
library "[[@TEST_NAME]]";

// A returned `partial` object initializes an element of an array, a tuple or
// a struct, or a field of a class.
base class Shape {
  var sides: i32;
  fn Make() -> partial Self { return {.sides = 3}; }
  virtual fn Sides(self) -> i32 { return self.sides; }
}

class Holder {
  var s: Shape;
}

fn Run() {
  var unused a: array(Shape, 2) = (Shape.Make(), Shape.Make());
  var unused t: (Shape, i32) = (Shape.Make(), 1);
  var unused s: {.x: Shape} = {.x = Shape.Make()};
  var unused h: Holder = {.s = Shape.Make()};
}
