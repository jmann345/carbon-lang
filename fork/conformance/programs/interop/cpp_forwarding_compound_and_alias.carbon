// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// COMPILE-ARGS: --clang-arg=-std=c++23
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   3
//   3

import Core library "io";
import Cpp inline '''c++
template <typename T> struct Tag {};
template <typename... Ts, typename... Tail>
void Comp(Tag<Ts>..., int& a, Tail&&... tail) { ((tail = &a), ...); }
template <typename T> using Id = T;
template <typename... Gap, typename... Tail>
void Alias(Id<Gap>&&..., int& a, Id<Tail>&&... tail) { ((tail = &a), ...); }
template <int... Ns, typename... Gap, typename... Tail>
void Paren(Gap&&..., int& a, Tail&&(...tail)) { ((tail = &a), ...); }
''';
fn Run() {
  var old: i32 = 1;
  var a: i32 = 3;
  var p: i32* = &old;
  Cpp.Paren(ref a, ref p);
  Core.Print(*p);
  p = &old;
  Cpp.Alias(ref a, ref p);
  Core.Print(*p);
  p = &old;
  Cpp.Comp(ref a, ref p);
  Core.Print(*p);
}
