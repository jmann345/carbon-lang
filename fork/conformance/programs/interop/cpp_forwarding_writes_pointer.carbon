// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// KNOWN-FAIL: OUTPUT-MISMATCH a `T&&` parameter is bound to a converted copy of a pointer variable, so what the function writes to it is lost
// EXPECT-STDOUT:
//   1
//   2

// A C++ function template that takes a forwarding reference `T&&` gets the
// pointer variable that it is called with, so the caller sees what it writes
// there, as in C++ (docs/design/values.md, "Reference expressions": a reference
// expression refers to an object in memory).

import Core library "io";
import Cpp;

inline Cpp '''
template <typename Pointer, typename Target>
void PointTo(Pointer&& pointer, Target& target) {
  pointer = &target;
}
''';

fn Run() -> i32 {
  var first: i32 = 1;
  var second: i32 = 2;
  var pointer: i32* = &first;

  Core.Print(*pointer);
  Cpp.PointTo(ref pointer, ref second);
  Core.Print(*pointer);
  return 0;
}
