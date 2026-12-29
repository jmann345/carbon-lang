// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   10
//   2
//   20
//
// Two classes without a name are written once, in one macro, and have fields of
// different types. Each object runs the destructor of its own class.

import Core library "io";
import Cpp inline '''c++
inline int last = 0;
struct First { int x; ~First() { last = 10; } };
struct Second { int x; ~Second() { last = 20; } };
#define LIST(X) X(A, First) X(B, Second)
#define DEFINE(name, T)             \
  struct { T member; } global##name; \
  using name = decltype(global##name); \
  static name Make##name() { return {}; }
LIST(DEFINE)
''';

fn UseA() {
  var unused a: Cpp.A = Cpp.MakeA();
  Core.Print(1);
}

fn UseB() {
  var unused b: Cpp.B = Cpp.MakeB();
  Core.Print(2);
}

fn Run() -> i32 {
  UseA();
  Core.Print(Cpp.last);
  UseB();
  Core.Print(Cpp.last);
  return 0;
}
