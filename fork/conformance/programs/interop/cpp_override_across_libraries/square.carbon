// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "square";

import Cpp inline '''c++
#ifndef SHAPE_H_
#define SHAPE_H_
struct Shape {
  virtual ~Shape() {}
  virtual int Corners() { return 0; }
};
inline int TenTimes(Shape& shape) { return 10 * shape.Corners(); }
#endif
''';

class Square {
  extend base: Cpp.Shape;
  override fn Corners(unused ref self) -> i32 { return 4; }
}
