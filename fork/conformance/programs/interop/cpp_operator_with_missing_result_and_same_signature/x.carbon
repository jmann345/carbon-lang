// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "x";

import Cpp inline '''c++
struct Num { int n; };
inline Num MakeNum(int n) { return Num{n}; }
''';

class X { var v: i32; }
class P { var k: i32; }

// C++ has one type for `P*` and `Core.Optional(P*)`, so it can call neither.
impl X as Core.AddWith(P*) where .Result = i32 {
  fn Op(self, unused other: P*) -> i32 { return self.v + 100; }
}
impl X as Core.AddWith(Core.Optional(P*)) where .Result = Cpp.Num {
  fn Op(self, unused other: Core.Optional(P*)) -> Cpp.Num {
    return Cpp.MakeNum(self.v + 200);
  }
}
impl X as Core.AddWith(i32) where .Result = i32 {
  fn Op(self, other: i32) -> i32 { return self.v + other + 300; }
}
