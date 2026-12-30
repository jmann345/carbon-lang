// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: COMPILE-FAIL the import of `Core.Optional(Cpp.Num)` needs a C++ declaration that only the library "x" has, and crashes after this error
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//
// The library "with_num" declares each type that the operators of `X` need.

import Core library "io";
import library "x";
import library "with_num";

fn Run() -> i32 {
  var x: X = {.v = 10};
  Core.Print(Add(&x));
  return 0;
}
