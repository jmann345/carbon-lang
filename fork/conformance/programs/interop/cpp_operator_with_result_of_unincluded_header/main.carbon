// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: OUTPUT-MISMATCH the operator with a string as its result takes a `float` only in the library that includes `<string_view>`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -1
//   -1
//
// The operator for `f64` is the better match for a `float`, and doesn't give an
// `int`. C++ must not convert the operand for the one for `i32` instead.

import Core library "io";
import library "x";
import library "with_header";
import library "without_header";

fn Run() -> i32 {
  var x: X = {.v = 10};
  Core.Print(AddFloatWithHeader(&x));
  Core.Print(AddFloatWithoutHeader(&x));
  return 0;
}
