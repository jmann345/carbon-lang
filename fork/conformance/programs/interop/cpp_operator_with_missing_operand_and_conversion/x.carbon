// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "x";

import Cpp inline '''c++
struct Num { int n; };
#ifndef JSON_H_
#define JSON_H_
struct Json {
  template <class T> operator T() const { return T{7}; }
};
#endif
''';

class X { var v: i32; }
impl X as Core.AddWith(Cpp.Num) where .Result = i32 {
  fn Op(self, unused other: Cpp.Num) -> i32 { return self.v + 100; }
}
impl X as Core.AddWith(i32) where .Result = i32 {
  fn Op(self, unused other: i32) -> i32 { return self.v + 200; }
}

inline Cpp '''c++
template <class T> concept InX = requires(const T& t) { t + Json(); };
inline int FindsOneInX() { return InX<Carbon::X>; }
''';

fn FindsOne() -> i32 { return Cpp.FindsOneInX(); }
