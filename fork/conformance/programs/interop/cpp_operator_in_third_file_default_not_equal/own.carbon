// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "own";

import library "x";
import Cpp;

class Own { var n: i32; }

// C++ has the operator without `const`.
impl X as Core.EqWith(const Own) {
  fn Equal(unused self, unused other: const Own) -> bool { return true; }
}
impl X as Core.EqWith(Own) {
  fn Equal(self, other: Own) -> bool { return self.v == other.n; }
}

inline Cpp '''c++
inline bool NotEqualInOwn(const Carbon::X& x, const Carbon::Own& own) {
  return x != own;
}
inline bool ReversedInOwn(const Carbon::X& x, const Carbon::Own& own) {
  return own == x;
}
''';

fn NotEqualInOwn(x: X, own: Own) -> bool { return Cpp.NotEqualInOwn(x, own); }
fn ReversedInOwn(x: X, own: Own) -> bool { return Cpp.ReversedInOwn(x, own); }
