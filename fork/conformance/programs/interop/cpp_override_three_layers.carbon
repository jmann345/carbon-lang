// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   111000
//   4
//
// Each Carbon layer overrides the public F and protected G. Only F is
// visible outside the hierarchy. A child can still call the last G.

import Core library "io";
import Cpp inline '''c++
struct Root {
  virtual int F() { return 11; }

 protected:
  virtual int G() { return 1; }
};
''';

base class A {
  extend base: Cpp.Root;
  override fn F(unused ref self) -> i32 { return 12; }
  override fn G(unused ref self) -> i32 { return 2; }
}
base class B {
  extend base: A;
  override fn F(unused ref self) -> i32 { return 13; }
  override fn G(unused ref self) -> i32 { return 3; }
}
base class C {
  extend base: B;
  override fn F(unused ref self) -> i32 { return 14; }
  override fn G(unused ref self) -> i32 { return 4; }
}

inline Cpp '''c++
template <typename T>
auto HasF(T* p, int) -> decltype(p->F()) { return 1; }
template <typename T>
int HasF(T*, long) { return 0; }
template <typename T>
auto HasG(T* p, int) -> decltype(p->G()) { return 1; }
template <typename T>
int HasG(T*, long) { return 0; }

int Access() {
  return 100000 * HasF<Carbon::A>(nullptr, 0) +
         10000 * HasF<Carbon::B>(nullptr, 0) +
         1000 * HasF<Carbon::C>(nullptr, 0) +
         100 * HasG<Carbon::A>(nullptr, 0) +
         10 * HasG<Carbon::B>(nullptr, 0) + HasG<Carbon::C>(nullptr, 0);
}
struct Child : Carbon::C {
  int Inside() { return G(); }
};
int Dispatch() {
  Child child;
  return child.Inside();
}
''';

fn Run() {
  Core.Print(Cpp.Access());
  Core.Print(Cpp.Dispatch());
}
