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

interface Take { fn F(n: Cpp.Num); }
class Y { var i: i32; }
impl Y as Take { fn F(unused n: Cpp.Num) {} }
class Box(T: Take) { var i: i32; }

impl X as Core.AddWith(bool) where .Result = Box(Y) {
  fn Op(self, unused other: bool) -> Box(Y) { return {.i = self.v}; }
}
