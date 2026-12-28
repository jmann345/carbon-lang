// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a library makes an object of a class of another library that extends a C++ class with virtual functions, or calls an override of it
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   40
//
// A library has a Carbon class that extends a C++ class and overrides a virtual
// function of it. Another library calls the method on an object of the class, and
// passes the object to C++ code that calls the virtual function
// (docs/design/interoperability/README.md: a Carbon class can `extend base` a C++
// class and override its virtual functions).

import Core library "io";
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
import library "square";

fn Run() -> i32 {
  var square: Square = {.base = Cpp.Shape.Shape()};
  Core.Print(square.Corners());
  Core.Print(Cpp.TenTimes(ref square));
  return 0;
}
