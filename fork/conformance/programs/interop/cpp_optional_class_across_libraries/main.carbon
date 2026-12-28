// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   1
//
// Both files declare the class. The type has the witnesses that C++ gives the class
// for `Core.Copy` and `Core.Destroy`. Each file makes a thunk for the copy
// constructor, and still the type is the same.

import Core library "io";
import Cpp inline '''c++
struct Item { int value; };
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
