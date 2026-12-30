// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// KNOWN-FAIL: COMPILE-FAIL an implementation file has each `impl` of its API file, also one with a type that its C++ code doesn't declare
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   20
//   20
//
// The implementation file of the library "x" doesn't declare the result of
// another `+`, and it only adds two objects of X.

import Core library "io";
import library "x";

fn Run() {
  var x: X = {.v = 10};
  Core.Print(AddInCarbon(&x));
  Core.Print(AddInCpp(&x));
}
