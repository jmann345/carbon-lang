// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --optimize=none
// KNOWN-FAIL: OUTPUT-MISMATCH the functions of the `impl`s of two files for a class in an unnamed namespace of one header have one symbol, so the program calls the wrong one
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   103
//   206
//
// The two libraries have the text of one header, `local.h`. Each has its own class
// `Local`, because the namespace has no name. The position of the class is the same
// in both, and so is its symbol. With one C++ AST for all files (`--share-cpp-ast`)
// there would be one class. With optimization the calls are inlined before the
// linker sees them.

import Core library "io";
import library "one";
import library "two";

fn Run() -> i32 {
  Core.Print(CountOne(3));
  Core.Print(CountTwo(3));
  return 0;
}
