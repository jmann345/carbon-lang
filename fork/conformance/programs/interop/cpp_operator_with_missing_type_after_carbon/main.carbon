// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// KNOWN-FAIL: COMPILE-FAIL the file imported the operator with the missing type for the Carbon code above the C++ code
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   20
//   20
//
// The library "without_num" doesn't declare the result of another `+`, and it
// only adds two objects of X.

import Core library "io";
import library "x";
import library "without_num";

fn Run() {
  var x: X = {.v = 10};
  Core.Print(AddInCarbon(&x));
  Core.Print(AddInCpp(&x));
}
