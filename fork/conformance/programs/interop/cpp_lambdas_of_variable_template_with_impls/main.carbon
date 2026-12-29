// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --share-cpp-ast --optimize=none
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes in lowering when the lambdas of two specializations of a C++ variable template each have an `impl` of one interface
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   206
//   103
//
// The functions of the two `impl`s have one symbol. The name that Clang has for each
// lambda has a number for a type without a name, which depends on the order in which a
// file asks. With that name, the program would call the wrong function.

import Core library "io";
import library "name";
import Cpp inline '''c++
''';

fn Run() -> i32 {
  Core.Print(Cpp.B.(Name.Count)(bool, 3));
  Core.Print(CountA(3));
  return 0;
}
