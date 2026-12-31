// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: COMPILE-FAIL a virtual Carbon method does not convert to a C++ pointer to a member function
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   105
//
// As in C++, a call through a pointer to a virtual method calls the method of
// the object's own class. It needs a vtable that C++ can use, which the root of
// a Carbon class hierarchy doesn't have.

import Core library "io";
import Cpp;

base class Shape {
  var n: i32;
  virtual fn Get(self) -> i32 { return self.n + 1; }
}

class Square {
  extend base: Shape;
  override fn Get(self) -> i32 { return self.base.n + 100; }
}

inline Cpp '''c++
using Member = int (Carbon::Shape::*)() const;
inline int Call(Member member, const Carbon::Shape& shape) {
  return (shape.*member)();
}
''';

fn Run() {
  var shape: Shape = {.n = 3};
  var square: Square = {.base = {.n = 5}};
  Core.Print(Cpp.Call(Shape.Get, shape));
  Core.Print(Cpp.Call(Shape.Get, square.base));
}
