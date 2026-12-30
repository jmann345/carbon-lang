// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: OUTPUT-MISMATCH the library that doesn't declare `Num` can't tell whether C++ has a type for the result
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   210
//   210
//
// C++ finds the same operator for a `P*` in both libraries.

import Core library "io";
import library "x";
import library "without_num";

fn Run() -> i32 {
  var x: X = {.v = 10};
  var p: P = {.k = 1};
  Core.Print(AddHere(&x, &p));
  Core.Print(Add(&x, &p));
  return 0;
}
