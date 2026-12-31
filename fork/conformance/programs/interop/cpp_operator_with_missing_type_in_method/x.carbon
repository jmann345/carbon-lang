// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "x";

import Cpp inline '''c++
struct Num { int n; };
inline Num MakeNum(int n) { return Num{n}; }
''';

class X { var v: i32; }

impl X as Core.AddWith(X) where .Result = i32 {
  fn Op(self, other: X) -> i32 { return self.v + other.v; }
}

class Box(T: type) {
  var value: T;
  fn Get(unused self, n: Cpp.Num) -> i32 { return n.n; }
}
var box: Box(i32) = {.value = 1};

impl X as Core.AddWith(bool) where .Result = Box(i32)* {
  fn Op(unused self, unused other: bool) -> Box(i32)* { return &box; }
}
