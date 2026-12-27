// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   100
//
// An unrelated caller can name F on X. It loses access through Y's
// private inheritance. The Carbon override should preserve that restriction.

import Core library "io";
import Cpp inline '''c++
struct X { virtual int F() { return 1; } };
struct Y : private X {};
''';

base class A {
  extend base: Cpp.Y;
  override fn F(unused ref self) -> i32 { return 2; }
}

inline Cpp '''c++
template <typename T>
auto HasF(T* p, int) -> decltype(p->F()) { return 1; }
template <typename T>
int HasF(T*, long) { return 0; }

int Access() {
  return 100 * HasF<X>(nullptr, 0) + 10 * HasF<Y>(nullptr, 0) +
         HasF<Carbon::A>(nullptr, 0);
}
''';

fn Run() { Core.Print(Cpp.Access()); }
