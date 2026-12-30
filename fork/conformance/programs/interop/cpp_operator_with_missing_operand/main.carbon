// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: COMPILE-FAIL the C++ code of a file doesn't declare the type of an operand, and each use of the operator is an error
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   111
//   20
//   1
//   11
//   1
//   0
//   0
//
// The C++ code of the library "without_num" uses operators of `X`. Other
// operators of `X` have a C++ type that this library doesn't declare. They are no
// error for the others, and C++ finds the same operator as in the library "x".

import Core library "io";
import library "x";
import library "without_num";

fn Run() {
  var x: X = {.v = 10};
  Core.Print(UseNum(&x));
  Core.Print(AddX(&x));
  Core.Print(if EqualX(&x) then 1 else 0);
  Core.Print(AddInt(&x));
  Core.Print(CanAddBool());
  Core.Print(CanAddNull());
  Core.Print(CanAddBraces());
}
