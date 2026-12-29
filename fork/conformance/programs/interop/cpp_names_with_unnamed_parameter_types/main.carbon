// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --share-cpp-ast --optimize=none
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   6
//   103
//   206
//   103
//
// The names that Clang has for a lambda, and for a class in a function, have the types
// of the parameters. Clang numbers a type without a name in the order in which a file
// asks for it. The `impl`s for the lambda and for the class must not change the number
// that a type has in this file.

import Core library "io";
import library "name";
import Cpp inline '''c++
''';

fn Run() -> i32 {
  Core.Print(Cpp.Call.(Other.Get)(bool));
  Core.Print(Cpp.Local.(Other.Get)(bool));
  Core.Print(Wrap(Cpp.SmallType).(Name.Count)(bool, 3));
  Core.Print(Wrap(Cpp.RedType).(Name.Count)(bool, 3));
  Core.Print(CountSmall(3));
  return 0;
}
