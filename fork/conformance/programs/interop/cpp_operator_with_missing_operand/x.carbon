// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "x";

import Cpp inline '''c++
struct Num { int n; };
inline Num MakeNum(int n) { return Num{n}; }
''';

class X { var v: i32; }
class HasNum { var num: Cpp.Num; }
class Other { var n: i32; }

impl X as Core.AddWith(X) where .Result = i32 {
  fn Op(self, other: X) -> i32 { return self.v + other.v; }
}
impl X as Core.AddWith(Cpp.Num) where .Result = i32 {
  fn Op(self, other: Cpp.Num) -> i32 { return 100 + self.v + other.n; }
}
impl X as Core.AddWith(HasNum) where .Result = Cpp.Num {
  fn Op(self, other: HasNum) -> Cpp.Num {
    return Cpp.MakeNum(200 + self.v + other.num.n);
  }
}
impl X as Core.AddWith(i32) where .Result = i32 {
  fn Op(self, other: i32) -> i32 { return self.v + other; }
}
impl X as Core.AddWith(bool) where .Result = Cpp.Num {
  fn Op(self, unused other: bool) -> Cpp.Num { return Cpp.MakeNum(self.v); }
}
impl X as Core.AddWith(HasNum*) where .Result = i32 {
  fn Op(self, unused other: HasNum*) -> i32 { return self.v; }
}
impl X as Core.AddWith(Other*) where .Result = i32 {
  fn Op(self, unused other: Other*) -> i32 { return self.v; }
}
impl X as Core.AddAssignWith(HasNum) {
  fn Op(ref self, other: HasNum) { self.v = self.v + other.num.n; }
}
impl X as Core.AddAssignWith(Other) {
  fn Op(ref self, other: Other) { self.v = self.v + other.n; }
}
impl X as Core.EqWith(X) {
  fn Equal(self, other: X) -> bool { return self.v == other.v; }
}
impl X as Core.EqWith(Cpp.Num) {
  fn Equal(self, other: Cpp.Num) -> bool { return self.v == other.n; }
}

inline Cpp '''c++
inline int AddNum(const Carbon::X* x) { return *x + Num{1}; }
''';

fn UseNum(x: X*) -> i32 { return Cpp.AddNum(x); }
