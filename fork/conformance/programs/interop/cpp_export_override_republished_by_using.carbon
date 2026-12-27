// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   33
//
// G is protected in A. A public using-declaration in U makes G public
// in U and B, giving access digits 0, 1, 1. Both calls on the same B
// object must reach B's override, including the call through U.

import Core library "io";
import Cpp inline '''c++
struct X { protected: virtual int G() { return 1; } };
''';

base class A {
  extend base: Cpp.X;
  override fn G(unused ref self) -> i32 { return 2; }
}

inline Cpp '''c++
struct U : Carbon::A { using Carbon::A::G; };
''';

base class B {
  extend base: Cpp.U;
  override fn G(unused ref self) -> i32 { return 3; }
}

inline Cpp '''c++
template <typename T>
auto HasG(T* p, int) -> decltype(p->G()) { return 1; }
template <typename T>
int HasG(T*, long) { return 0; }
int Acc() {
  return 100 * HasG<Carbon::A>(nullptr, 0) + 10 * HasG<U>(nullptr, 0) +
         HasG<Carbon::B>(nullptr, 0);
}
int Call() {
  Carbon::B b;
  U& u = b;
  return u.G() * 10 + b.G();
}
''';

fn Run() {
  Core.Print(Cpp.Acc());
  Core.Print(Cpp.Call());
}
