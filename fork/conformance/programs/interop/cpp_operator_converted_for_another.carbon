// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: OUTPUT-MISMATCH C++ doesn't see the `impl` that it can't call, and converts the operand for another one
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   -1
//   9
//   -1
//
// C++ can't call the operators that return a tuple. A `char` is promoted to the
// `int` of the first one, so C++ must not convert it for the second one. The
// `[]` for `bool` is an exact match, but it would have to be a member, which
// hides that of a base class.

import Core library "io";
import Cpp;

class X { var v: i32; }
impl X as Core.AddWith(i32) where .Result = (i32, i32) {
  fn Op(self, n: i32) -> (i32, i32) { return (self.v, n); }
}
impl X as Core.AddWith(i64) where .Result = i32 {
  fn Op(self, unused n: i64) -> i32 { return self.v + 1; }
}
impl X as Core.IndexWith(bool) where .ElementType = (i32, i32) {
  fn At(self, unused b: bool) -> (i32, i32) { return (self.v, 1); }
}
impl X as Core.IndexWith(i32) where .ElementType = i32 {
  fn At(self, n: i32) -> i32 { return self.v - n; }
}

inline Cpp '''c++
template <class T, class U>
int AddOr(const T& t, const U& u) {
  if constexpr (requires { t + u; }) { return t + u; } else { return -1; }
}
template <class T, class U>
int SubscriptOr(const T& t, const U& u) {
  if constexpr (requires { t[u]; }) { return t[u]; } else { return -1; }
}
inline int AddLong(const Carbon::X& x) { return AddOr(x, 1L); }
inline int AddChar(const Carbon::X& x) { return AddOr(x, 'a'); }
inline int SubscriptInt(const Carbon::X& x) { return SubscriptOr(x, 1); }
inline int SubscriptBool(const Carbon::X& x) { return SubscriptOr(x, true); }
''';

fn Run() -> i32 {
  let x: X = {.v = 10};
  Core.Print(Cpp.AddLong(x));
  Core.Print(Cpp.AddChar(x));
  Core.Print(Cpp.SubscriptInt(x));
  Core.Print(Cpp.SubscriptBool(x));
  return 0;
}
