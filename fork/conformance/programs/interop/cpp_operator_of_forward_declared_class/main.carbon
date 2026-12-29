// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   20
//   24
//   24
//
// `class X;` and `class X {...}` declare one class (docs/design/README.md,
// "Declarations, Definitions, and Scopes"). So C++ has the operators of a class
// that is declared before its definition, and doesn't use one of its C++ base.

import Core library "io";
import library "shapes";
import Cpp inline '''c++
#ifndef BASE
#define BASE
class Base {
 public:
  int b = 7;
  int operator+(const Base& o) const { return 1000 + b + o.b; }
};
#endif
''';

inline Cpp '''c++
template <typename T>
int HasAdd() { return requires(const T& t) { t + t; } ? 1 : 0; }
inline int HasAddX() { return HasAdd<Carbon::X>(); }
inline int Twice(const Carbon::X& x) { return x + x; }
inline int TwiceDerived(const Carbon::Derived& x) { return x + x; }
''';

fn Run() {
  Core.Print(Cpp.HasAddX());
  let x: X = {.v = 10};
  Core.Print(Cpp.Twice(x));
  var derived: Derived = {.base = Cpp.Base.Base(), .v = 12};
  Core.Print(Cpp.TwiceDerived(derived));
  Core.Print(derived + derived);
}
