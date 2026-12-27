// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// COMPILE-ARGS: --clang-arg=-std=c++23
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   9
//   9
//
// The expansion of decltype(g) has the width of the earlier parameter
// pack. With no arguments in g, both pointers belong to t.

import Core library "io";
import Cpp inline '''c++
template <typename T> using Id = T;
template <typename... G, typename... T>
int F(G&&... g, int& a, Id<decltype(g)>... h, T&&... t) {
  ((t = &a), ...);
  return 10 * sizeof...(G) + sizeof...(T);
}
''';

fn Run() {
  var old: i32 = 1;
  var a: i32 = 3;
  var p: i32* = &old;
  var q: i32* = &old;
  Core.Print(Cpp.F(ref a, ref p, ref q));
  a = 9;
  Core.Print(*p);
  Core.Print(*q);
}
