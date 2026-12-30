// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// KNOWN-FAIL: COMPILE-FAIL the compiler stops at a `CHECK` if a function that is overridden has a parameter with a default value
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   40
//   30
//

import Core library "io";

base class Shape {
  var n: i32;
  virtual fn Scale(unused self, by: i32 = 4) -> i32 { return by; }
}

class Square {
  extend base: Shape;
  override fn Scale(unused self, by: i32) -> i32 { return by * 10; }
}

fn Call(shape: Shape*) -> i32 { return shape->Scale(); }

fn Run() {
  var shape: Shape = {.n = 0};
  var square: Square = {.base = {.n = 0}};
  Core.Print(Call(&shape));
  Core.Print(Call(&square.base));
  let shape_ptr: Shape* = &square.base;
  Core.Print(shape_ptr->Scale(3));
}
