// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --share-cpp-ast
// KNOWN-FAIL: COMPILE-FAIL with one C++ AST, a second file gives a Carbon class a C++ class of its own: "no matching function for call to 'ReadInCpp'"
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   4
//
// A C++ function of the library takes a Carbon class of the library. The library
// and this file call it.

import Core library "io";
import Cpp;
import library "lib";

fn Run() {
  let counter: Counter = {.n = 4};
  Core.Print(ReadThroughLib(3));
  Core.Print(Cpp.ReadInCpp(counter));
}
