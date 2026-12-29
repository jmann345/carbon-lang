// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

namespace Shapes;

base class Shapes.Shape {
  var size: i32;
  virtual fn Area(self) -> i32;
  virtual fn Corners(self) -> i32;
}

base class Shapes.Square {
  extend base: Shapes.Shape;
  override fn Area(self) -> i32;
  override fn Corners(self) -> i32;
}

base class Box(T: type) {
  var size: i32;
  virtual fn Area(self) -> i32;
}
virtual fn Box(T: type).Area(self) -> i32 { return self.size * 100; }
