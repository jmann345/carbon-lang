// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// KNOWN-FAIL: COMPILE-FAIL the compiler stops at a `CHECK` if a virtual function is defined outside its class with the keyword `virtual` or `override`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   6
//
// Function modifiers must match between the forward declaration and the
// definition (docs/design/declaring_entities.md, "Modifier keywords").

import Core library "io";

base class Shape {
  var n: i32;
  virtual fn Get(self) -> i32;
}

virtual fn Shape.Get(self) -> i32 { return self.n; }

class Square {
  extend base: Shape;
  override fn Get(self) -> i32;
}

override fn Square.Get(self) -> i32 { return self.base.n + 1; }

fn Call(shape: Shape*) -> i32 { return shape->Get(); }

fn Run() {
  var shape: Shape = {.n = 5};
  var square: Square = {.base = {.n = 5}};
  Core.Print(Call(&shape));
  Core.Print(Call(&square.base));
}
