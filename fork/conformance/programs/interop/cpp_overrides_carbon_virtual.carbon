// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: RUN-FAIL a virtual call in Carbon stops the program if a C++ class overrides the function and the root of the hierarchy is a Carbon class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   20
//   32
//   33
//   7
//   63
//   41
//
// A C++ class overrides functions of a Carbon class, and Carbon calls them, also
// one that returns a small class, which C++ and Carbon return in different ways.
// `Hexagon` is a Carbon class below the C++ class.

import Core library "io";
import Cpp;

class Size {
  var width: i32;
  var height: i32;
}

abstract class Shape {
  impl as Core.DestroyImpl { fn Op(unused ref self) {} }
  abstract fn Sides(self) -> i32;
  virtual fn Bounds(unused self, scale: i32) -> Size {
    return {.width = scale, .height = scale};
  }
  virtual fn Grow(unused ref self, unused by: i32) {}
}

fn SidesOf(shape: Shape*) -> i32 { return shape->Sides(); }
fn WidthOf(shape: Shape, scale: i32) -> i32 { return shape.Bounds(scale).width; }
fn GrowIt(ref shape: Shape) { shape.Grow(4); }

inline Cpp '''c++
struct Triangle : Carbon::Shape {
  int size = 10;
  int Sides() const override { return 3; }
  Carbon::Size Bounds(int scale) const override {
    Carbon::Size result;
    result.width = size * scale;
    result.height = 1;
    return result;
  }
  void Grow(int by) & override { size += by; }
};
''';

class Hexagon {
  extend base: Cpp.Triangle;
  override fn Sides(unused self) -> i32 { return 6; }
}

fn Run() {
  var triangle: Cpp.Triangle = Cpp.Triangle.Triangle();
  Core.Print(SidesOf(&triangle) + 8);
  Core.Print(WidthOf(triangle, 2));
  GrowIt(ref triangle);
  var copy: Cpp.Triangle = triangle;
  triangle.size = 1;
  Core.Print(WidthOf(copy, 2) + 4);
  Core.Print(WidthOf(triangle, 3) + 30);

  var hexagon: Hexagon = {.base = Cpp.Triangle.Triangle()};
  Core.Print(SidesOf(&hexagon) + 1);
  Core.Print(10 * hexagon.Sides() + SidesOf(&triangle));
  Core.Print(WidthOf(hexagon, 4) + 1);
}
