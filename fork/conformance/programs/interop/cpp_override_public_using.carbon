// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   110
//   3
//
// U makes G public. Unrelated C++ callers should see it on U and B,
// while it remains protected on X. Carbon also calls it on B.

import Core library "io";
import Cpp inline '''c++
struct X {
 protected:
  virtual int G() { return 1; }
};
struct U : X { using X::G; };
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

int Access() {
  return 100 * HasG<U>(nullptr, 0) + 10 * HasG<Carbon::B>(nullptr, 0) +
         HasG<X>(nullptr, 0);
}
''';

fn Run() {
  Core.Print(Cpp.Access());
  var b: B = {.base = Cpp.U.U()};
  Core.Print(b.G());
}
