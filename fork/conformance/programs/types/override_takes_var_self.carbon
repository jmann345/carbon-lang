// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   41
//   41
//   40
//
// An override can take `var self` if the function of the base class takes `self`.
// It gets a copy of the whole object, and the caller's object stays as it is.

import Core library "io";

base class Shape {
  var sides: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.sides = self.sides}; } }
  virtual fn Next(self) -> i32 { return self.sides; }
}

class Square {
  extend base: Shape;
  var size: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      return {.base = {.sides = self.sides}, .size = self.size};
    }
  }
  override fn Next(var self) -> i32 {
    self.size += 1;
    return self.size;
  }
}

fn Run() {
  var shape: Shape = {.sides = 4};
  Core.Print(shape.Next());
  var square: Square = {.base = {.sides = 4}, .size = 40};
  Core.Print(square.Next());
  let as_shape: Shape* = &square;
  Core.Print(as_shape->Next());
  Core.Print(square.size);
}
