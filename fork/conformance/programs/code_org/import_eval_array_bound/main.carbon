// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// KNOWN-FAIL: COMPILE-FAIL a call to an imported eval function cannot provide a constant array bound
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//
// The array bound requires a constant call to the imported function.

import Core library "io";
import library "a";

fn Run() -> i32 {
  let values: array(i32, E(1)) = (17, 42);
  Core.Print(values[1]);
  return 0;
}
