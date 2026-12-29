// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "shapes";

virtual fn Shapes.Shape.Area(unused self) -> i32 { return 0; }
virtual fn Shapes.Shape.Corners(unused self) -> i32 { return 1; }

override fn Shapes.Square.Area(self) -> i32 {
  return self.base.size * self.base.size;
}
override fn Shapes.Square.Corners(unused self) -> i32 { return 4; }
