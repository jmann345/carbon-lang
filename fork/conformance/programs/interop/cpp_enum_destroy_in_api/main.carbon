// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH the implementation file skips the enum destructor declared in its API
// COMPILE-ARGS: --share-cpp-ast
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   9
//
// The API declares the destructor. The implementation file looks it
// up for the local variable, with the same native enum declaration.

import Core library "io";
import library "tag";

fn Run() {
  UseTag();
  Core.Print(9);
}
