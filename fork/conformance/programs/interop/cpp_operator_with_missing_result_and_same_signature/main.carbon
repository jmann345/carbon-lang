// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: COMPILE-FAIL the library that doesn't declare `Num` can't tell that C++ has a type for the result of the second operator
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   317
//   317
//   317
//   -1
//
// The library "without_num" doesn't declare the result of the operator for
// `Core.Optional(P*)`. C++ can call neither this one nor the one for `P*`. That is
// an error for a `P*`, and a `Both` converts to `i32` as if there were none.

import Core library "io";
import library "x";
import library "without_num";

fn Run() -> i32 {
  var x: X = {.v = 10};
  var p: P = {.k = 1};
  Core.Print(InCpp(&x, &p));
  Core.Print(InCarbon(&x, &p));
  Core.Print(InTemplate(&x, &p));
  Core.Print(PointerInTemplate(&x, &p));
  return 0;
}
