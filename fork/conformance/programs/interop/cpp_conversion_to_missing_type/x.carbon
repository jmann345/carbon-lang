// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "x";

import Cpp inline '''c++
struct Num { int n; };
inline Num MakeNum(int n) { return Num{n}; }
''';

class X { var v: i32; }
class ToNum { var n: i32; }
impl ToNum as Core.ImplicitAs(Cpp.Num) {
  fn Convert(self) -> Cpp.Num { return Cpp.MakeNum(self.n); }
}

impl X as Core.AddWith(X) where .Result = i32 {
  fn Op(self, other: X) -> i32 { return self.v + other.v; }
}
impl X as Core.AddWith(ToNum) where .Result = i32 {
  fn Op(self, other: ToNum) -> i32 { return self.v + other.n; }
}
