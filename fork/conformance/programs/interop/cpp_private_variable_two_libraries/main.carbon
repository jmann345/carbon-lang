// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// Two libraries have a private variable of the same name. A C++ template that
// has the address of a variable as an argument has an instance for each.

import Core library "io";
import library "a";
import library "b";

fn Run() -> i32 {
  Core.Print(ReadInA());
  Core.Print(ReadInB());
  return 0;
}
