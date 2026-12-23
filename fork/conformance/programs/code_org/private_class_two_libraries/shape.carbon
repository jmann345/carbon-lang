// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shape";

base class Shape {
  virtual fn Sides(unused self) -> i32 { return 0; }
}

fn CountSides(shape: Shape*) -> i32 { return shape->Sides(); }
