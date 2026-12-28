// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   201
//
// An `eval fn` reads a field of its parameter, an object of a class that
// inherits its vtable pointer: an inherited field and one of its own.

import Core library "io";

base class Shape {
  var n: i32;
  virtual fn Get(self) -> i32 { return self.n; }
}

class Square {
  extend base: Shape;
  var m: i32;
  override fn Get(self) -> i32 { return self.n + 100 * self.m; }
  eval fn Sum(self) -> i32 { return self.n + 100 * self.m; }
}

eval fn Inherited(s: Square) -> i32 { return s.n; }
eval fn Own(s: Square) -> i32 { return s.m; }

fn Run() -> i32 {
  Core.Print(Inherited({.base = {.n = 1}, .m = 2}));
  Core.Print(Own({.base = {.n = 1}, .m = 2}));
  Core.Print(({.base = {.n = 1}, .m = 2} as Square).Sum());
  return 0;
}
