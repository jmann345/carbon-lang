// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1202
//   799
//
// A generic function of a library makes C++ pointers to Carbon methods. The code
// for it is in this file, which has no C++ in it.

import Core library "io";
import library "counter";

fn Run() {
  let from_bool: (bool, i32) = AddAndSub(true, {.n = 7});
  Core.Print(from_bool.1);
  let from_i32: (i32, i32) = AddAndSub(1 as i32, {.n = 3});
  Core.Print(from_i32.1 + from_i32.0);
}
