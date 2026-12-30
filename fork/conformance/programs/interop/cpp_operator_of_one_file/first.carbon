// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "first";

import library "x";

import Cpp inline '''c++
#ifndef ADD_OR_H_
#define ADD_OR_H_
struct Num { int n; };
struct ToNum { int n; operator Num() const { return Num{n}; } };
inline Num MakeNum(int n) { return Num{n}; }
inline ToNum MakeToNum(int n) { return ToNum{n}; }
// Adds with the operator that every file finds, if there is one.
template <class T, class U> inline int AddOr(const T& t, const U& u, int otherwise) {
  if constexpr (requires { t + u; }) {
    return t + u;
  } else {
    return otherwise;
  }
}
#endif
''';

impl X as Core.AddWith(Cpp.Num) where .Result = i32 {
  fn Op(self, other: Cpp.Num) -> i32 { return 100 + self.v + other.n; }
}

inline Cpp '''c++
inline int DirectInFirst(Carbon::X* x) { return *x + Num{1}; }
inline int ConvertsInFirst(Carbon::X* x) { return *x + ToNum{2}; }
inline int HeaderInFirst(Carbon::X* x) { return AddOr(*x, Num{1}, -1); }
''';

fn DirectFirst(x: X*) -> i32 { return Cpp.DirectInFirst(x); }
fn ConvertsFirst(x: X*) -> i32 { return Cpp.ConvertsInFirst(x); }
fn HeaderFirst(x: X*) -> i32 { return Cpp.HeaderInFirst(x); }
fn CarbonFirst(x: X*) -> i32 {
  let to_num: Cpp.ToNum = Cpp.MakeToNum(3);
  return *x + to_num;
}
