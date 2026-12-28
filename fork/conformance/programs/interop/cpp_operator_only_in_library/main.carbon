// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// The class has an operator in the C++ of the library, and not in the C++ of this
// file. This file can't name the type `Sum(Cpp.Meters)`, but it can pass on an object
// of it.

import Core library "io";
import Cpp inline '''c++
struct Meters {
  int value;
};
''';
import library "sum";

fn Run() -> i32 {
  Core.Print(CountOf(MakeSum()));
  return 0;
}
