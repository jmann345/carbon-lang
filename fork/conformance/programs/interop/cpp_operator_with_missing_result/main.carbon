// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   10
//   110
//   20
//   11
//   -1
//   -1
//
// Two operators of `X` give a `Num`. The C++ code of the library "without_num"
// doesn't declare it, so it can't call them. It can call the others, and it
// doesn't use one of those where the library "x" uses one of these.

import Core library "io";
import library "x";
import library "without_num";

fn Run() -> i32 {
  var x: X = {.v = 10};
  Core.Print(AddBoolHere(&x));
  Core.Print(AddFloatHere(&x));
  Core.Print(AddX(&x));
  Core.Print(AddOne(&x));
  Core.Print(AddBool(&x));
  Core.Print(AddFloat(&x));
  return 0;
}
