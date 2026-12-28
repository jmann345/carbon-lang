// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: LINK-FAIL the symbol of a function of an `impl` for a class with a constrained argument differs between files, as in `generics/impl_for_class_with_constraint_across_libraries`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   2
//
// This file finds the special `impl` for `Box(Cpp.Item)`. The result 1 would be
// worse than the undefined symbol: the general `impl` is for another type.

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
