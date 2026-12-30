// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "own";

import Core library "io";
import library "x";
import Cpp;

class Own { var n: i32; }

impl X as Core.EqWith(Own) {
  fn Equal(self, other: Own) -> bool {
    Core.Print(1);
    return self.v == other.n;
  }
}
impl Own as Core.EqWith(X) {
  fn Equal(self, other: X) -> bool {
    Core.Print(2);
    return self.n == other.v;
  }
}

inline Cpp '''c++
inline void InOwn(const Carbon::X& x, const Carbon::Own& own) {
  (void)(x == own);
  (void)(own == x);
}
''';

fn UseInOwn(x: X, own: Own) { Cpp.InOwn(x, own); }
