// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "x";

import Cpp inline '''c++
enum E { A };
using EnumFn = int (*)(E);
#ifndef INT_FN_H_
#define INT_FN_H_
using IntFn = int (*)(int);
#endif
#ifndef SIZE_H_
#define SIZE_H_
template <class T> int Size(T) { return sizeof(T); }
#endif
''';

class X { var v: i32; }
impl X as Core.AddWith(Cpp.EnumFn) where .Result = i32 {
  fn Op(self, unused other: Cpp.EnumFn) -> i32 { return self.v + 100; }
}
impl X as Core.AddWith(Cpp.IntFn) where .Result = i32 {
  fn Op(self, unused other: Cpp.IntFn) -> i32 { return self.v + 200; }
}

inline Cpp '''c++
template <class T> concept InX = requires(const T& t) { t + Size; };
inline int FindsOneInX() { return InX<Carbon::X>; }
''';

fn FindsOne() -> i32 { return Cpp.FindsOneInX(); }
