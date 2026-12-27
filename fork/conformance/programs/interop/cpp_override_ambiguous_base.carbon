// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   22

import Core library "io";
import Cpp inline '''c++
struct X { virtual int F() { return 1; } };
struct Y { virtual int F() { return 3; } };
struct U : X, Y {};
''';

base class A {
  extend base: Cpp.U;
  override fn F(unused ref self) -> i32 { return 2; }
}

inline Cpp '''c++
template <typename T>
auto HasF(T* p, int) -> decltype(p->F()) { return 1; }
template <typename T>
int HasF(T*, long) { return 0; }
int Visible() { return HasF<Carbon::A>(nullptr, 0); }
int Call(X& x, Y& y) { return 10 * x.F() + y.F(); }
int Both() { Carbon::A a; return Call(a, a); }
''';

fn Run() {
  Core.Print(Cpp.Visible());
  Core.Print(Cpp.Both());
}
