// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "x";

import Cpp inline '''c++
struct Num { int n; };
inline Num MakeNum() { return Num{1}; }
''';

class X { var v: i32; }

impl X as Core.AddWith(i32) where .Result = i32 {
  fn Op(self, other: i32) -> i32 { return self.v + other; }
}
// C++ has no tuples, so it can't call this in any file.
impl X as Core.AddWith(f64) where .Result = (Cpp.Num, i32) {
  fn Op(unused self, unused other: f64) -> (Cpp.Num, i32) {
    return (Cpp.MakeNum(), 2);
  }
}

inline Cpp '''c++
inline int AddFloatHere(const Carbon::X* x) { return *x + 1.5f; }
''';

fn AddFloatHere(x: X*) -> i32 { return Cpp.AddFloatHere(x); }
