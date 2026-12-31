// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: OUTPUT-MISMATCH the operator with a tuple as its result takes a `float` only in the library that doesn't declare `Num`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   11
//
// C++ finds the same operator for a `float` in both libraries.

import Core library "io";
import library "x";
import library "without_num";

fn Run() -> i32 {
  var x: X = {.v = 10};
  Core.Print(AddFloatHere(&x));
  Core.Print(AddFloat(&x));
  return 0;
}
