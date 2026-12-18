// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   7
//
// A C++ class with two non-empty bases is imported, an object is built in
// C++, and Carbon converts the derived pointer to each base to read both
// fields. Virtual and diamond bases are the bullet's remaining slice.

import Core library "io";
import Cpp;

inline Cpp '''
struct A { int a; };
struct B { int b; };
struct C : A, B {};

auto MakeC() -> C {
  C c;
  c.a = 5;
  c.b = 7;
  return c;
}
''';

fn Run() -> i32 {
  var c: Cpp.C = Cpp.MakeC();
  let pa: Cpp.A* = &c;
  let pb: Cpp.B* = &c;
  Core.Print(pa->a);
  Core.Print(pb->b);
  return 0;
}
