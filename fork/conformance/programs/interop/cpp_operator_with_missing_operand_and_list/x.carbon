// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "x";

import Cpp inline '''c++
struct Num { int n; };
''';

class Other { var n: i32; }
class X { var v: i32; }
impl X as Core.AddAssignWith(Cpp.Num) {
  fn Op(ref self, unused other: Cpp.Num) { self.v = 100; }
}
impl X as Core.AddAssignWith(Other) {
  fn Op(ref self, unused other: Other) { self.v = 200; }
}

inline Cpp '''c++
template <class T> concept InX = requires(T& t) { t += {.n = 1}; };
inline int FindsOneInX() { return InX<Carbon::X>; }
''';

fn FindsOne() -> i32 { return Cpp.FindsOneInX(); }
