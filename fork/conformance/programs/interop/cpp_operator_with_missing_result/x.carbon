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
impl X as Core.AddWith(i32) where .Result = i32 {
  fn Op(self, other: i32) -> i32 { return self.v + other; }
}
impl X as Core.AddWith(bool) where .Result = Cpp.Num {
  fn Op(self, unused other: bool) -> Cpp.Num { return Cpp.MakeNum(self.v); }
}
impl X as Core.AddWith(f64) where .Result = HasNum {
  fn Op(self, unused other: f64) -> HasNum {
    return {.num = Cpp.MakeNum(100 + self.v)};
  }
}

inline Cpp '''c++
inline int AddBoolHere(const Carbon::X* x) { return (*x + true).n; }
inline int AddFloatHere(const Carbon::X* x) { return (*x + 1.5f).num.n; }
''';

fn AddBoolHere(x: X*) -> i32 { return Cpp.AddBoolHere(x); }
fn AddFloatHere(x: X*) -> i32 { return Cpp.AddFloatHere(x); }
