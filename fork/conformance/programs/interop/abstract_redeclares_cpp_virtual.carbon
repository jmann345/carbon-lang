// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a Carbon class declares a virtual function of its C++ base again as `abstract`
// EXPECT-EXIT: 4
//
// An `abstract` class can declare a function that is `virtual` in its base as
// an `abstract` one (docs/design/classes.md, "Virtual modifier keywords", the
// row for `abstract`). A class that extends it has to override the function,
// and a call through the C++ base finds the override.

import Cpp;

inline Cpp '''c++
struct Shape {
  virtual ~Shape() {}
  virtual int Sides() const { return 1; }
};
inline int CountSides(const Shape& shape) { return shape.Sides(); }
''';

abstract class Polygon {
  extend base: Cpp.Shape;
  abstract fn Sides(self) -> i32;
}

class Square {
  extend base: Polygon;
  override fn Sides(unused self) -> i32 { return 4; }
}

fn Run() -> i32 {
  var square: Square = {.base = {.base = Cpp.Shape.Shape()}};
  return Cpp.CountSides(square);
}
