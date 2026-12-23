// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a `const` object of a class with virtual functions is initialized with a struct literal
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//
// A `const` object has the same vtable as any other object of its class.

import Core library "io";

base class Shape {
  virtual fn Sides(self) -> i32 { return 1; }
}

class Square {
  extend base: Shape;
  override fn Sides(self) -> i32 { return 42; }
}

fn Run() -> i32 {
  var square: const Square = {.base = {}};
  let shape: const Shape* = &square;
  Core.Print(shape->Sides());
  return 0;
}
