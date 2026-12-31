// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   503
//   15
//   7
//   21
//
// C++ and Carbon pass arguments and results of these types in different ways: a
// small class, a string view, and an integer of 128 bits next to floating point
// numbers. A virtual call from C++ on a Carbon object converts them.

import Core library "io";
import Cpp library "<string_view>";

class Size {
  var width: i32;
  var height: i32;
}

abstract class Shape {
  impl as Core.DestroyImpl { fn Op(unused ref self) {} }
  abstract fn Scaled(self, size: Size, by: i32) -> Size;
  abstract fn Name(self, prefix: str) -> str;
  virtual fn Area(unused self, unused a: f64, b: i128, unused c: f64) -> i128 {
    return b;
  }
  virtual fn Grow(unused ref self, unused ref by: i32) {}
}

class Square {
  extend base: Shape;
  var width: i32;
  override fn Scaled(self, size: Size, by: i32) -> Size {
    return {.width = size.width * by, .height = self.width};
  }
  override fn Name(unused self, prefix: str) -> str { return prefix; }
  override fn Area(self, unused a: f64, b: i128, unused c: f64) -> i128 {
    return b + (self.width as i128);
  }
  override fn Grow(ref self, ref by: i32) {
    self.width += by;
    by = self.width;
  }
}

inline Cpp '''c++
inline int Scaled(const Carbon::Shape& shape) {
  Carbon::Size size;
  size.width = 1;
  size.height = 2;
  size = shape.Scaled(size, 5);
  return 100 * size.width + size.height;
}
inline int Area(const Carbon::Shape& shape) {
  return static_cast<int>(shape.Area(1.5, 12, 2.5));
}
inline int NameSize(const Carbon::Shape& shape) {
  return static_cast<int>(shape.Name("squares").size());
}
inline int Grow(Carbon::Shape& shape) {
  int by = 9;
  shape.Grow(by);
  shape.Grow(by);
  return by - 3;
}
''';

fn Run() {
  var square: Square = {.base = {}, .width = 3};
  Core.Print(Cpp.Scaled(square));
  Core.Print(Cpp.Area(square));
  Core.Print(Cpp.NameSize(square));
  Core.Print(Cpp.Grow(ref square));
}
