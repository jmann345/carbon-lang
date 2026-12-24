// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL a `Core.Optional` of a C++ class is another type in each file, so a file can't use the one that a function of another library returns
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   1
//
// Both files declare the class. `Core.Optional` needs `Core.Copy`, and the `impl`
// for a C++ class has a function that each file makes for itself. So the types
// are not the same. This also happens with `--share-cpp-ast`, and for each class
// with an argument `T: Core.Copy` or `T: Core.Default`.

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
