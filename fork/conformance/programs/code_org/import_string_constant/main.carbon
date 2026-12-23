// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a file uses a string constant of a library
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// The library "text" defines a string with `let`, and this file uses it.

import Core library "io";
import library "text";

fn Run() -> i32 {
  Core.Print(greeting.Size() as i32);
  return 0;
}
