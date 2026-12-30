// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --share-cpp-ast
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   1271
//
// This file emits a C++ function of the library that leaves out an argument. The
// default value is defined in the library, which doesn't use it.

import Core library "io";
import library "lib";
import Cpp;

fn Run() {
  Core.Print(Use(2));
  Core.Print(Cpp.Without());
}
