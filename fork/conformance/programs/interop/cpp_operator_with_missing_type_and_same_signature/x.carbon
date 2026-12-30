// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "x";

import Cpp inline '''c++
struct Num { int n; };
inline Num MakeNum(int n) { return Num{n}; }
''';

class X { var v: i32; }
base class P { var k: i32; }
class D { extend base: P; }

// C++ has no tuples, so it can't call the first one in any file. It has one type
// for `P*` and `Core.Optional(P*)`, so it calls the second one for both.
impl X as Core.AddWith(P*) where .Result = (Cpp.Num, i32) {
  fn Op(self, unused other: P*) -> (Cpp.Num, i32) {
    return (Cpp.MakeNum(self.v), 100);
  }
}
impl X as Core.AddWith(Core.Optional(P*)) where .Result = i32 {
  fn Op(self, unused other: Core.Optional(P*)) -> i32 { return self.v + 200; }
}
impl X as Core.AddWith(bool) where .Result = i32 {
  fn Op(self, unused other: bool) -> i32 { return self.v + 300; }
}

// C++ can call neither of the first two, because it can't tell which one.
impl X as Core.SubWith(P*) where .Result = Cpp.Num {
  fn Op(self, unused other: P*) -> Cpp.Num { return Cpp.MakeNum(self.v + 100); }
}
impl X as Core.SubWith(Core.Optional(P*)) where .Result = Cpp.Num {
  fn Op(self, unused other: Core.Optional(P*)) -> Cpp.Num {
    return Cpp.MakeNum(self.v + 200);
  }
}
impl X as Core.SubWith(i32) where .Result = i32 {
  fn Op(self, other: i32) -> i32 { return self.v + other + 300; }
}
