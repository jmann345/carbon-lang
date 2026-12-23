// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a `partial` object that a function returns becomes a value of the class, if the class has virtual functions
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// An object of type `partial Shape` converts to `Shape`, which sets the pointer
// to the vtable (docs/design/classes.md, "Partial class type").

import Core library "io";

base class Shape {
  var sides: i32;
  fn Make() -> partial Self { return {.sides = 3}; }
  virtual fn Sides(self) -> i32 { return self.sides; }
}

fn CountSides(shape: Shape) -> i32 { return shape.Sides(); }

fn Run() -> i32 {
  Core.Print(CountSides(Shape.Make()));
  return 0;
}
