// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

eval fn Twice(n: i32) -> i32 { return n * 2; }

class Buffer(N: i32) { var data: array(i32, Twice(N)); }

base class Shape {
  virtual fn Sides(unused self) -> i32 { return 0; }
  virtual fn Save(unused self, unused buffer: Buffer(2)*) {}
}

base class Polygon(T: type) {
  extend base: Shape;
  var sides: i32;
  override fn Sides(self) -> i32 { return self.sides; }
}
