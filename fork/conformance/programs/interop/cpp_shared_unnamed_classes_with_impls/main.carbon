// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --share-cpp-ast
// KNOWN-FAIL: OUTPUT-MISMATCH two files that share the C++ AST give a C++ class without a name different symbols, so the program calls the wrong function
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   1
//
// Clang numbers the classes without a name in the order in which a file asks for their
// names, and this file asks for `B` first.

import Core library "io";
import library "name";
import Cpp inline '''c++
''';

fn Run() -> i32 {
  Core.Print(Box(Cpp.B).(Name.Get)());
  Core.Print(Box(Cpp.A).(Name.Get)());
  return 0;
}
