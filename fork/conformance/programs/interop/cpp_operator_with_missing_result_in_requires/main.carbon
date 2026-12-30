// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: OUTPUT-MISMATCH a `requires` in the library that doesn't declare `Num` is false for an operator that C++ can use where `Num` is declared
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   317
//   -1
//
// The library "without_num" doesn't declare the result of the operator for
// `Core.Optional(P*)`. C++ can call neither this one nor the one for `P*`. So a
// `requires` is false for a `P*`, and a `Both` converts to `i32`.

import Core library "io";
import library "x";
import library "without_num";

fn Run() -> i32 {
  var x: X = {.v = 10};
  var p: P = {.k = 1};
  Core.Print(InTemplate(&x, &p));
  Core.Print(PointerInTemplate(&x, &p));
  return 0;
}
