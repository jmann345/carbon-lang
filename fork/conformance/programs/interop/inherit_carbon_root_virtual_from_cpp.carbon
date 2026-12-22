// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: RUN-FAIL a virtual call from C++ on a class whose root is a Carbon class crashes
// EXPECT-EXIT: 41
//
// Through a pointer to a Carbon base class, C++ calls the virtual method of the
// object's own class: C++ uses the methods of a Carbon class as its members
// (docs/design/interoperability/README.md, "Using Carbon from C++").

import Cpp;

base class Shape {
  virtual fn Sides(unused self) -> i32 { return 1; }
}

class Square {
  extend base: Shape;
  override fn Sides(unused self) -> i32 { return 4; }
}

inline Cpp '''c++
inline int SidesOf(Carbon::Shape* _Nonnull shape) { return shape->Sides(); }
''';

fn Run() -> i32 {
  var shape: Shape = {};
  var square: Square = {.base = {}};
  return 10 * Cpp.SidesOf(&square) + Cpp.SidesOf(&shape);
}
