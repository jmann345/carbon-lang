// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

abstract class Shape {
  abstract fn Area(self) -> i32;
  virtual fn Name(unused self) -> i32 { return 1; }
}
abstract class Round {
  extend base: Shape;
  abstract fn Radius(self) -> i32;
}
abstract class Holder(T: type) {
  abstract fn Get(self) -> i32;
}

fn AreaOf(shape: Shape*) -> i32 { return shape->Area(); }
