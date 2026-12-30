// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "second";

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

impl X as Core.AddWith(const Cpp.Num) where .Result = i32 {
  fn Op(self, other: const Cpp.Num) -> i32 { return 200 + self.v + other.n; }
}

inline Cpp '''c++
inline int DirectInSecond(Carbon::X* x) { return *x + Num{1}; }
inline int ConvertsInSecond(Carbon::X* x) { return *x + ToNum{2}; }
inline int HeaderInSecond(Carbon::X* x) { return AddOr(*x, Num{1}, -1); }
''';

fn DirectSecond(x: X*) -> i32 { return Cpp.DirectInSecond(x); }
fn ConvertsSecond(x: X*) -> i32 { return Cpp.ConvertsInSecond(x); }
fn HeaderSecond(x: X*) -> i32 { return Cpp.HeaderInSecond(x); }
fn CarbonSecond(x: X*) -> i32 {
  let to_num: Cpp.ToNum = Cpp.MakeToNum(3);
  return *x + to_num;
}
