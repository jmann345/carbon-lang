// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   -1
//   -1
//   12
//   23
//   45
//   30
//
// C++ can't have a tuple, so it can't call `x + true`. It must not convert
// `true` to `int` for the other `+` either. Carbon can call both.

import Core library "io";
import Cpp inline '''c++
struct Num {
  int n;
  operator int() const { return n; }
};
inline Num MakeNum() { return {5}; }

namespace pack {
struct Num { int n; };
inline Num MakeNum() { return {5}; }
template <class... Ts> int operator+(const Ts&...) { return 1000; }
}  // namespace pack
''';

class X { var v: i32; }

impl X as Core.AddWith(i32) where .Result = i32 {
  fn Op(self, n: i32) -> i32 { return self.v + n; }
}
impl X as Core.AddWith(bool) where .Result = (i32, i32) {
  fn Op(self, unused b: bool) -> (i32, i32) { return (self.v + 2, 0); }
}
impl X as Core.AddWith(Cpp.Num) where .Result = {.a: i32} {
  fn Op(self, n: Cpp.Num) -> {.a: i32} { return {.a = self.v + n.n + 8}; }
}
// For C++, the template in `pack` is as good as this one. Carbon has an impl for
// exactly these types (docs/design/expressions/arithmetic.md).
impl X as Core.AddWith(Cpp.pack.Num) where .Result = {.a: i32} {
  fn Op(self, n: Cpp.pack.Num) -> {.a: i32} {
    return {.a = self.v + n.n + 30};
  }
}
// Only declared above the first C++ code.
impl X as Core.AddWith(f64) where .Result = i32;

inline Cpp '''c++
template <class T, class U>
int AddOr(const T& t, const U& u) {
  if constexpr (requires { t + u; }) { return t + u; } else { return -1; }
}
inline int AddInt(const Carbon::X& x) { return AddOr(x, 1); }
inline int AddBool(const Carbon::X& x) { return AddOr(x, true); }
inline int AddNum(const Carbon::X& x) { return AddOr(x, Num{5}); }
''';

impl X as Core.AddWith(f64) where .Result = i32 {
  fn Op(self, unused n: f64) -> i32 { return self.v + 20; }
}

inline Cpp '''c++
inline int AddDouble(const Carbon::X& x) { return x + 1.5; }
''';

fn Run() -> i32 {
  let x: X = {.v = 10};
  Core.Print(Cpp.AddInt(x));
  Core.Print(Cpp.AddBool(x));
  Core.Print(Cpp.AddNum(x));
  Core.Print((x + true).0);
  Core.Print((x + Cpp.MakeNum()).a);
  Core.Print((x + Cpp.pack.MakeNum()).a);
  Core.Print(Cpp.AddDouble(x));
  return 0;
}
