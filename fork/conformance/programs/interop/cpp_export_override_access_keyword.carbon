// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//
// The public base signature controls access to F, even when the Carbon
// override is declared private. Probe access from an unrelated C++ caller.

import Core library "io";
import Cpp inline '''c++
struct X { virtual int F() { return 1; } };
''';

base class A {
  extend base: Cpp.X;
  private override fn F(unused ref self) -> i32 { return 2; }
}

inline Cpp '''c++
template <typename T>
auto HasF(T* p, int) -> decltype(p->F()) { return 1; }
template <typename T>
int HasF(T*, long) { return 0; }
int Acc() { return HasF<Carbon::A>(nullptr, 0); }
''';

fn Run() { Core.Print(Cpp.Acc()); }
