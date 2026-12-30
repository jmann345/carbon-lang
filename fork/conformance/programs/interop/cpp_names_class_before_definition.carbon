// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL a class that C++ names between its declaration and its definition is another class for the C++ code after the definition
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// `class Shape;` and `class Shape {...}` declare one class (docs/design/README.md,
// "Declarations, Definitions, and Scopes"). Without the first `inline Cpp`, this
// works.

import Core library "io";
import Cpp;

class Shape;

inline Cpp '''c++
struct Holder { Carbon::Shape* shape; };
''';

class Shape {
  var sides: i32;
  fn Get(self) -> i32 { return self.sides; }
}

inline Cpp '''c++
inline int Sides(const Carbon::Shape& shape) { return shape.Get(); }
''';

fn Run() {
  var shape: Shape = {.sides = 3};
  Core.Print(Cpp.Sides(shape));
}
