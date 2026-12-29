// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// KNOWN-FAIL: COMPILE-FAIL the compiler stops at a `CHECK` if an `override fn` has a struct pattern as a parameter
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   21
//

import Core library "io";

base class Shape {
  var n: i32;
  virtual fn Join(unused self, {.x = x: i32, .y = y: i32}) -> i32 {
    return x * 10 + y;
  }
}

class Mirrored {
  extend base: Shape;
  override fn Join(unused self, {.x = x: i32, .y = y: i32}) -> i32 {
    return y * 10 + x;
  }
}

fn Call(shape: Shape*) -> i32 { return shape->Join({.x = 1, .y = 2}); }

fn Run() {
  var shape: Shape = {.n = 0};
  var mirrored: Mirrored = {.base = {.n = 0}};
  Core.Print(Call(&shape));
  Core.Print(Call(&mirrored.base));
}
