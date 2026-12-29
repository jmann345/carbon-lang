// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// CARBON-BUILD: a.carbon b.carbon main.carbon
// COMPILE-ARGS: --share-cpp-ast
// KNOWN-FAIL: OUTPUT-MISMATCH with one C++ syntax tree, the default arguments of the first file are used in every file
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   5
//
// Two files declare one C++ function with different default arguments, which C++
// allows for a function that is not inline. Each file uses its own.

import Core library "io";
import library "a";
import library "b";

fn Run() {
  Core.Print(GetA());
  Core.Print(GetB());
}
