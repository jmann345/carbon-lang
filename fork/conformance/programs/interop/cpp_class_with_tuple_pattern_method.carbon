// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: COMPILE-FAIL a function that is exported to C++ gets a parameter for each element of a tuple or struct pattern, and the call of the Carbon function passes them on without the tuple
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// C++ uses a Carbon class that has a virtual function with a tuple pattern as a
// parameter. It doesn't call the function.

import Core library "io";
import Cpp;

base class Shape {
  var size: i32;
  virtual fn Area(self, (width: i32, height: i32)) -> i32 {
    return self.size * width * height;
  }
}

inline Cpp '''
inline int SizeOf(const Carbon::Shape& shape) { return shape.size; }
''';

fn Run() {
  var shape: Shape = {.size = 3};
  Core.Print(Cpp.SizeOf(shape));
}
