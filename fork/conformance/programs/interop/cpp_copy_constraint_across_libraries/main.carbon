// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   2
//
// Both files declare the C++ class. A type has the same `impl` in each file
// (docs/design/generics/terminology.md, "Coherence"), so this file finds the special
// one for `Box(Cpp.Item)`, and not the general one.

import Core library "io";
import Cpp inline '''c++
struct Item {
  Item() {}
  Item(const Item& other) : value(other.value) {}
  ~Item() {}
  int value = 0;
};
''';
import library "box";

fn Run() -> i32 {
  Core.Print(KindInLibrary());
  Core.Print(Box(Cpp.Item).(Kind.Get)());
  return 0;
}
