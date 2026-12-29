// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when C++ gets a class that a function declares
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   3
//
// Two functions each pass a class of their own to a C++ template. The classes
// have the same name, but the template has an instance for each.

import Core library "io";
import Cpp inline '''c++
template <typename T>
int Call(const T& t) { return t.Get(); }
''';

fn First() -> i32 {
  class Local {
    fn Get(unused self) -> i32 { return 11; }
  }
  let local: Local = {};
  return Cpp.Call(local);
}

fn Second() -> i32 {
  class Local {
    fn Get(unused self) -> i32 { return 3; }
  }
  let local: Local = {};
  return Cpp.Call(local);
}

fn Run() {
  Core.Print(First());
  Core.Print(Second());
}
