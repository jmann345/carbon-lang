// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   210
//   210
//   317
//   210
//   210
//   317
//
// The library "without_num" doesn't declare a type that some results need. C++
// calls the same operators as in the library "with_num", which declares it.

import Core library "io";
import library "x";
import library "with_num";
import library "without_num";

fn Run() -> i32 {
  var x: X = {.v = 10};
  var p: P = {.k = 1};
  var d: D = {.base = {.k = 1}};
  Core.Print(AddDerivedWithNum(&x, &d));
  Core.Print(AddPointerWithNum(&x, &p));
  Core.Print(SubtractEitherWithNum(&x, &p));
  Core.Print(AddDerivedWithoutNum(&x, &d));
  Core.Print(AddPointerWithoutNum(&x, &p));
  Core.Print(SubtractEitherWithoutNum(&x, &p));
  return 0;
}
