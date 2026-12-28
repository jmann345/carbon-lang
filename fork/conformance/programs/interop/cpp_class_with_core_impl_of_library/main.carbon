// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL a file does not find the `impl` of a library for a C++ class and an interface of `Core`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   4
//
// C++ can't copy the class. The library has an `impl` for it, and this file imports
// the library.

import Core library "io";
import Cpp inline '''c++
struct Item {
  Item() {}
  Item(const Item&) = delete;
  int value = 4;
};
''';
import library "item";

fn Run() -> i32 {
  Core.Print(CopyInLibrary());
  Core.Print(CopyOf(Cpp.Item.Item()).value);
  return 0;
}
