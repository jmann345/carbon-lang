// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   111
//   20
//   1
//
// The C++ code of the library "without_num" uses operators of `X`. Other
// operators of `X` have a C++ type that this library doesn't declare. They are
// not there for it, but they are no error.

import Core library "io";
import library "x";
import library "without_num";

fn Run() {
  var x: X = {.v = 10};
  Core.Print(UseNum(&x));
  Core.Print(AddX(&x));
  Core.Print(if EqualX(&x) then 1 else 0);
}
