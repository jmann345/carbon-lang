// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL C++ cannot use a class that a generic function declares
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   2
//
// A class in a generic function is another type for each argument of the
// function, so a C++ template has an instance for each.

import Core library "io";
import Cpp inline '''c++
template <typename T> int Count(const T&) {
  static int n = 0;
  return ++n;
}
''';

fn CountLocal[T: Core.Copy](x: T) -> i32 {
  class Local { var value: T; }
  return Cpp.Count({.value = x} as Local);
}

fn Run() -> i32 {
  Core.Print(CountLocal(1 as i32));
  Core.Print(CountLocal(true));
  Core.Print(CountLocal(2 as i32));
  return 0;
}
