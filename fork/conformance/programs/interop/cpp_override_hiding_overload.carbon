// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   100
//   221
//
// F(int) hides the public F() on A and keeps its own protected access.
// Child calls it directly. Through Root both virtual slots still dispatch.

import Core library "io";
import Cpp inline '''c++
struct Root {
  virtual int F() { return 1; }
  int Call() { return 10 * F(0) + F(); }

 protected:
  virtual int F(int) { return 3; }
};
''';

base class A {
  extend base: Cpp.Root;
  override fn F(unused ref self, unused k: i32) -> i32 { return 2; }
}

inline Cpp '''c++
template <typename T>
auto HasZero(T* p, int) -> decltype(p->F()) { return 1; }
template <typename T>
int HasZero(T*, long) { return 0; }
template <typename T>
auto HasOne(T* p, int) -> decltype(p->F(0)) { return 1; }
template <typename T>
int HasOne(T*, long) { return 0; }

int Access() {
  return 100 * HasZero<Root>(nullptr, 0) + 10 * HasZero<Carbon::A>(nullptr, 0) +
         HasOne<Carbon::A>(nullptr, 0);
}
struct Child : Carbon::A {
  int Inside() { return 100 * F(0) + Call(); }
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
