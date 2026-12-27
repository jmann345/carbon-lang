// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// COMPILE-ARGS: --clang-arg=-std=c++23
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   112
//   9
//   9
//
// The explicit i32 supplies one element of G. Both g and h consume one
// integer before the final pack of two forwarding references.

import Core library "io";
import Cpp inline '''c++
template <typename T> using Id = T;
template <typename... G, typename... T>
int Rebind(G... g, int& a, Id<decltype(g)>... h, T&&... tail) {
  ((tail = &a), ...);
  return 100 * sizeof...(g) + 10 * sizeof...(h) + sizeof...(tail);
}
''';

fn Run() {
  var old: i32 = 1;
  var a: i32 = 3;
  var p: i32* = &old;
  var q: i32* = &old;
  Core.Print(Cpp.Rebind(i32, old, ref a, old, ref p, ref q));
  a = 9;
  Core.Print(*p);
  Core.Print(*q);
}
