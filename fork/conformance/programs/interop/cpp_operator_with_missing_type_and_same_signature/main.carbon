// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: COMPILE-FAIL the library that doesn't declare `Num` can't tell that C++ has no type for the result of the first operator
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   210
//   210
//   210
//   210
//
// C++ calls the same operator for a pointer in both libraries. It must not
// convert the pointer to `bool` for the third one.

import Core library "io";
import library "x";
import library "without_num";

fn Run() -> i32 {
  var x: X = {.v = 10};
  var p: P = {.k = 1};
  var d: D = {.base = {.k = 1}};
  Core.Print(AddDerivedHere(&x, &d));
  Core.Print(AddPointerHere(&x, &p));
  Core.Print(AddDerived(&x, &d));
  Core.Print(AddPointer(&x, &p));
  return 0;
}
