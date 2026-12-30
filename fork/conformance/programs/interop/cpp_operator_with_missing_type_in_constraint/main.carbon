// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// KNOWN-FAIL: COMPILE-FAIL the result of another operator is a generic class, and a function in the interface of its constraint has the missing type
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   20
//   20
//
// The library "without_num" only adds two objects of X.

import Core library "io";
import library "x";
import library "without_num";

fn Run() {
  var x: X = {.v = 10};
  Core.Print(AddInCarbon(&x));
  Core.Print(AddInCpp(&x));
}
