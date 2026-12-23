// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// KNOWN-FAIL: LINK-FAIL a call of a Clang builtin is a call of a function that does not exist
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   3
//
// C++ code calls `__builtin_popcount` and `__builtin_ctz` like functions, and so
// does Carbon code that names them through `Cpp`. Clang expands such a call in
// place, and there is no function with that name.

import Core library "io";
import Cpp;

fn Run() -> i32 {
  Core.Print(Cpp.__builtin_popcount(255));
  Core.Print(Cpp.__builtin_ctz(40));
  return 0;
}
