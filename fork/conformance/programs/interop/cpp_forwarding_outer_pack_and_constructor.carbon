// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// COMPILE-ARGS: --clang-arg=-std=c++23
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   4
//   30
//   5
//   6
//   0
//   7
//   6
//   2
//   8
//   8

import Core library "io";
import Cpp inline '''c++
// 1: abbreviated packs. 2: class template pack and two method packs.
void Auto(auto&&... none, int& t, auto&&... ps) { ((ps = &t), ...); }
template <typename... Cs>
struct Holder {
  int n = 6;
  template <typename... Gap, typename Mid, typename... Tail>
  int Set(Cs... cs, Gap&&..., int& a, Mid&& mid, Tail&&... tail);
};
template <typename... Cs>
template <typename... Gap, typename Mid, typename... Tail>
int Holder<Cs...>::Set(Cs... cs, Gap&&..., int& a, Mid&& mid, Tail&&... tail) {
  mid = &a;
  ((tail = &n), ...);
  return (0 + ... + cs);
}
using H2 = Holder<int, int>;
using H0 = Holder<>;
struct Made {
  int n;
  template <typename... Gap, typename... Tail>
  Made(Gap&&..., int& a, Tail&&... tail) : n(sizeof...(Tail)) { ((tail = &a), ...); }
};
''';
fn Run() {
  var old: i32 = 1;
  var a: i32 = 3;
  var p: i32* = &old;
  var q: i32* = &old;
  Cpp.Auto(ref a, ref p, ref q);
  a = 4;
  Core.Print(*p);
  Core.Print(*q);
  var h: Cpp.H2 = Cpp.H2.Holder();
  p = &old; q = &old;
  Core.Print(h.Set(10 as i32, 20 as i32, ref a, ref p, ref q));
  a = 5;
  Core.Print(*p);
  Core.Print(*q);
  var h0: Cpp.H0 = Cpp.H0.Holder();
  p = &old; q = &old;
  Core.Print(h0.Set(ref a, ref p, ref q));
  a = 7;
  Core.Print(*p);
  Core.Print(*q);
  p = &old; q = &old;
  var m: Cpp.Made = Cpp.Made.Made(ref a, ref p, ref q);
  a = 8;
  Core.Print(m.n);
  Core.Print(*p);
  Core.Print(*q);
}
