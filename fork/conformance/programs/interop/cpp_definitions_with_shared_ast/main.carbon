// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --share-cpp-ast
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   28
//   3
//   4
//   6
//   6
//   4
//   6
//   8
//
// With one C++ syntax tree for all files, the definitions in the inline C++ code
// of a file are in the object file of that file only, and other files use them.
// The vtable of a class can be in more than one, and the linker merges them.

import Core library "io";
import library "shapes";

import Cpp inline '''c++
int in_main = 8;
int Sides(Shape& shape) { return shape.Sides(); }
int SidesOfShape() { Shape shape; return Sides(shape); }
int SidesOfCube() { Cube cube; return Sides(cube); }
int CallTwice(int n) { return twice(n) + Alias(n); }
int Next() { return Outer::Counter().Next(); }
''';

fn Run() {
  Core.Print(Cpp.plain);
  Core.Print(Cpp.CallTwice(7));
  Core.Print(Cpp.GetInC());
  Core.Print(Cpp.Outer.in_namespace);
  Core.Print(Cpp.Next());
  Core.Print(Cpp.Outer.Counter.count);
  Core.Print(Cpp.SidesOfShape());
  Core.Print(Cpp.SidesOfCube());
  Core.Print(Cpp.in_main);
}
