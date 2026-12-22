// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: COMPILE-FAIL an `override fn` of a Carbon class is private to C++ callers
// EXPECT-EXIT: 42
//
// C++ calls a public method that a Carbon class declares with `override`: C++
// uses the methods of a Carbon class as its members
// (docs/design/interoperability/README.md, "Using Carbon from C++").

import Cpp inline '''c++
struct Shape { virtual int Sides() { return 1; } };
''';

class Polygon {
  extend base: Cpp.Shape;
  var sides: i32;
  override fn Sides(ref self) -> i32 { return self.sides; }
}

inline Cpp '''c++
inline int SidesOf(Carbon::Polygon& polygon) { return polygon.Sides(); }
''';

fn Run() -> i32 {
  var polygon: Polygon = {.base = Cpp.Shape.Shape(), .sides = 42};
  return Cpp.SidesOf(ref polygon);
}
