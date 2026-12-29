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
