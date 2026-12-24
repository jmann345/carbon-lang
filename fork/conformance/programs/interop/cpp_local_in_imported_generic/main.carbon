// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the compiler stops at a `CHECK` when a generic function of another library has a local variable of a C++ class without an initializer
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//
// Both files declare the class.

import Core library "io";
import Cpp inline '''c++
struct Counter { int value; };
''';
import library "store";

fn Run() -> i32 {
  Core.Print(CountTo(true));
  return 0;
}
