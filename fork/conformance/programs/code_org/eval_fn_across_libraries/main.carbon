// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// KNOWN-FAIL: COMPILE-FAIL a call to an `eval fn` of another library is no constant
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//
// A call to an `eval fn` with constant arguments is a constant
// (docs/design/metaprogramming.md), also if another library has the function.

import Core library "io";
import library "numbers";

fn Run() -> i32 {
  let numbers: array(i32, Next(1)) = (1, 2);
  Core.Print(numbers[1]);
  return 0;
}
