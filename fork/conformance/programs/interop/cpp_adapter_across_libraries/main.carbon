// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a library uses a class of another library that adapts a C++ class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//
// A library has a Carbon class that adapts a C++ class, and functions that take
// and return it. Another library calls them (docs/design/classes.md, "Adapters": a
// class can adapt any type, and is a type of its own).

import Core library "io";
import Cpp inline '''c++
struct Point { int x; int y; };
inline Point MakePoint(int x, int y) { return {x, y}; }
''';
import library "pixel";

fn Run() -> i32 {
  Core.Print(Row(MakePixel(3, 4)));
  return 0;
}
