// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1001
//   5
//   66
//
// Prot changes the access of F, and Same inherits F unchanged. The
// exported overrides in the two branches follow their respective bases.

import Core library "io";
import Cpp inline '''c++
struct Root {
  virtual int F() { return 1; }
  int Call() { return F(); }
};
''';

base class A {
  extend base: Cpp.Root;
  override fn F(unused ref self) -> i32 { return 2; }
}

inline Cpp '''c++
struct Prot : Carbon::A {
 protected:
  int F() override { return 3; }
};
struct Same : Carbon::A {};
''';

base class B {
  extend base: Cpp.Prot;
  override fn F(unused ref self) -> i32 { return 4; }
}
base class C {
  extend base: B;
  override fn F(unused ref self) -> i32 { return 5; }
}
base class D {
  extend base: Cpp.Same;
  override fn F(unused ref self) -> i32 { return 6; }
}

inline Cpp '''c++
template <typename T>
auto HasF(T* p, int) -> decltype(p->F()) { return 1; }
template <typename T>
int HasF(T*, long) { return 0; }

int Access() {
  return 1000 * HasF<Carbon::A>(nullptr, 0) +
         100 * HasF<Carbon::B>(nullptr, 0) +
         10 * HasF<Carbon::C>(nullptr, 0) + HasF<Carbon::D>(nullptr, 0);
}
struct Child : Carbon::C {
  int Inside() { return F(); }
};
int ProtectedCall() {
  Child child;
  return child.Inside();
}
int PublicCalls() {
  Carbon::D d;
  return 10 * d.F() + d.Call();
}
''';

fn Run() {
  Core.Print(Cpp.Access());
  Core.Print(Cpp.ProtectedCall());
  Core.Print(Cpp.PublicCalls());
}
