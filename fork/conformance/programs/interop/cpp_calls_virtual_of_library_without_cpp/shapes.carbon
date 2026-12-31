// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

class Size {
  var width: i32;
  var height: i32;
}

base class Shape {
  virtual fn Bounds(unused self, scale: i32) -> Size {
    return {.width = scale, .height = 1};
  }
  virtual fn Sides(unused self) -> i32 { return 1; }
}

// `main.carbon` doesn't show this class to C++.
class Square {
  extend base: Shape;
  var width: i32;
  override fn Bounds(self, scale: i32) -> Size {
    return {.width = self.width * scale, .height = self.width};
  }
}

fn MakeSquare(width: i32) -> Square { return {.base = {}, .width = width}; }
fn SidesOf(shape: Shape*) -> i32 { return shape->Sides(); }
