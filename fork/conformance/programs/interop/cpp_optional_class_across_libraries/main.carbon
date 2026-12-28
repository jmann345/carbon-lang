// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL a function of another library that returns a `Core.Optional` of a C++ class can't be used, and the compiler stops at a `CHECK` after the error
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   1
//
// Both files declare the class. The type has the C++ destructor as a part of an
// `impl`, and a C++ function of another library is not found.

import Core library "io";
import Cpp inline '''c++
#ifndef ITEM_H_
#define ITEM_H_
struct Item { int value; };
#endif
''';
import library "find";

fn Run() -> i32 {
  let four: Core.Optional(Cpp.Item) = Find(4);
  if (four.HasValue()) {
    Core.Print(four.Get().value);
  }
  if (not Find(0).HasValue()) {
    Core.Print(1);
  }
  return 0;
}
