// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// COMPILE-ARGS: --clang-arg=-std=c++23
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   7
//   9
//   9
//
// Two expansions of the same empty parameter pack surround a forwarding
// reference. Its target differs from the target of the final pack.

import Core library "io";
import Cpp inline '''c++
template <typename T> using Id = T;
template <typename... G, typename P, typename... T>
int Rebind(G&&... g, int& a, Id<decltype(g)>... h, P&& first,
           Id<decltype(g)>... k, int& b, T&&... tail) {
  first = &a;
  ((tail = &b), ...);
  return 100 * sizeof...(h) + 10 * sizeof...(k) + sizeof...(tail);
}
''';

fn Run() {
  var old: i32 = 1;
  var a: i32 = 3;
  var b: i32 = 5;
  var p: i32* = &old;
  var q: i32* = &old;
  var r: i32* = &old;
  Core.Print(Cpp.Rebind(ref a, ref p, ref b, ref q, ref r));
  a = 7;
  b = 9;
  Core.Print(*p);
  Core.Print(*q);
  Core.Print(*r);
}
