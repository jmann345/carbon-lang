// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   631
//   211
//   1
//
// The library that defines the classes has no `import Cpp`, so it doesn't know
// how C++ returns a small class. A virtual call from C++ works all the same, and
// so does one from the library on an object that C++ copied.

import Core library "io";
import Cpp;
import library "shapes";

inline Cpp '''c++
inline int BoundsOf(const Carbon::Shape& shape) {
  Carbon::Size size = shape.Bounds(2);
  return 100 * size.width + 10 * size.height + shape.Sides();
}
inline int CopyAndCall(const Carbon::Shape& shape) {
  Carbon::Shape copy = shape;
  return Carbon::SidesOf(&copy);
}
''';

fn Run() {
  var square: Square = MakeSquare(3);
  Core.Print(Cpp.BoundsOf(square));
  var shape: Shape = {};
  Core.Print(Cpp.BoundsOf(shape));
  Core.Print(Cpp.CopyAndCall(shape));
}
