// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   2
//   2
//   2
//
// A call of a `virtual eval fn` runs the override of the object's class
// (docs/design/classes.md, "Virtual methods"), also if the object is a
// temporary made from constants, so that the compiler could evaluate the call.
// The base class's body gives 1.

import Core library "io";

base class Shape {
  var n: i32;
  virtual eval fn Get(ref self) -> i32 { return self.n; }
  eval fn CallGet(ref self) -> i32 { return self.Get(); }
}

base class Square {
  extend base: Shape;
  var m: i32;
  override eval fn Get(ref self) -> i32 { return self.m; }
}

class Small {
  extend base: Square;
}

fn Run() -> i32 {
  var s: Square = {.base = {.n = 1}, .m = 2};
  Core.Print(s.Get());
  Core.Print(({.base = {.n = 1}, .m = 2} as Square).Get());
  Core.Print(({.base = {.n = 1}, .m = 2} as Square).CallGet());
  Core.Print(({.base = {.base = {.n = 1}, .m = 2}} as Small).Get());
  return 0;
}
