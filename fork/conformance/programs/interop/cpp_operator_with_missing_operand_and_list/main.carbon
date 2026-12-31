// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: COMPILE-FAIL the C++ code of a file doesn't declare the type of an operand, and each use of the operator is an error
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   0
//
// A list with the name of a field can be for two classes, so C++ can't choose one
// of two operators. The library "without_type" doesn't declare the operand `Num`
// of one of them. It must not call the other one.

import Core library "io";
import library "x";
import library "without_type";

fn Run() {
  Core.Print(FindsOne());
  Core.Print(FindsOneWithoutType());
}
