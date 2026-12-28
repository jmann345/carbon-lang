// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: OUTPUT-MISMATCH a C++ class can override a Carbon function that takes `var self`, without an error, and a call from Carbon runs the function of the base class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   700
//   700
//
// `Square` overrides `Shape.Area` in C++. A call from Carbon and one from C++ run
// the same function. An error at the override, as in Carbon, is right too.

import Core library "io";
import Cpp;

inline Cpp '''c++
struct Root {
  int r = 1;
  virtual int R() { return r; }
};
''';

base class Shape {
  extend base: Cpp.Root;
  var sides: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      return {.base = Cpp.Root.Root(), .sides = self.sides};
    }
  }
  virtual fn Area(var self) -> i32 { return self.sides; }
}

inline Cpp '''c++
struct Square : Carbon::Shape {
  Square(const Carbon::Shape& s) : Carbon::Shape(s) {}
  int size = 7;
  int Area() const override { return size * 100; }
};
inline Carbon::Shape* _Nonnull Get(Carbon::Shape* _Nonnull s) {
  return new Square(*s);
}
inline int CallArea(Carbon::Shape* _Nonnull s) { return s->Area(); }
''';

fn Run() {
  var shape: Shape = {.base = Cpp.Root.Root(), .sides = 4};
  let square: Shape* = Cpp.Get(&shape);
  Core.Print(square->Area());
  Core.Print(Cpp.CallArea(square));
}
