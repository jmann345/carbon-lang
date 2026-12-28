// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// KNOWN-FAIL: OUTPUT-MISMATCH the check that rejects an override of a function with `var self` doesn't recognize it as `self:? form(var Self)`, so the function of the base class runs
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   700
//   700
//
// `self:? form(var Self)` is the same parameter as `var self`. A call of a
// `virtual` method runs the implementation of the class of the object that it is
// called on. An error instead, as for `virtual_method_var_self`, is right too.

import Core library "io";

base class Shape {
  var sides: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.sides = self.sides}; } }
  virtual fn Area(self:? form(var Self)) -> i32 { return self.sides; }
}

class Square {
  extend base: Shape;
  var size: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      return {.base = {.sides = self.sides}, .size = self.size};
    }
  }
  override fn Area(self:? form(var Self)) -> i32 { return self.size * 100; }
}

fn Run() {
  var square: Square = {.base = {.sides = 4}, .size = 7};
  Core.Print(square.Area());
  let shape: Shape* = &square;
  Core.Print(shape->Area());
}
