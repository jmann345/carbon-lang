// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// KNOWN-FAIL: COMPILE-FAIL C++ completes the class Shape to look for a conversion, and one of its virtual functions has a type that the file doesn't declare
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   20
//
// The library "without_num" only adds two objects of X.

import Core library "io";
import library "x";
import library "without_num";

fn Run() {
  var x: X = {.v = 10};
  Core.Print(AddX(&x));
}
