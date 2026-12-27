// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

import Cpp inline '''c++
inline int Twice(int x) { return 2 * x; }
''';

class Param { var n: i32; }

base class Shape {
  var k: i32;
  virtual fn Area(self: Self, p: Param) -> i32 { return self.k * p.n; }
}

fn AreaOf(s: Shape*, n: i32) -> i32 {
  let p: Param = {.n = n};
  return s->Area(p);
}

fn Scale(x: i32) -> i32 { return Cpp.Twice(x); }
