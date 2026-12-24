// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the compiler stops at a `CHECK` when the C++ base class of a Carbon object is initialized, and that class has two base classes with virtual functions
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7

import Core library "io";
import Cpp inline '''c++
struct Named { virtual int Name() const { return 7; } };
struct Sized { virtual int Size() const { return 1; } };
struct Thing : Named, Sized {};
''';

class Box {
  extend base: Cpp.Thing;
  var weight: i32;
}

fn Run() -> i32 {
  var box: Box = {.base = Cpp.Thing.Thing(), .weight = 1};
  Core.Print(box.Name());
  return 0;
}
