// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --share-cpp-ast
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   1
//   3
//   5
//   4
//
// With one C++ AST for all files, this file can use the classes of the library that
// have no name. It asks for them in another order than the library does.

import Core library "io";
import library "name";
import Cpp inline '''c++
''';

fn Run() -> i32 {
  Core.Print(Cpp.B.(Name.Get)());
  Core.Print(Cpp.A.(Name.Get)());
  Core.Print(Cpp.A.(Other.Get)());
  Core.Print(Box(Cpp.B).(Name.Get)());
  Core.Print(Box(Cpp.A).(Name.Get)());
  return 0;
}
