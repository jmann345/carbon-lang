// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   17
//   3
//   10
//
// Each implementation has its own private Adjust. Both public wrappers
// are called from outside the library.

import Core library "io";
import library "math";

fn Run() {
  Core.Print(Plus(10));
  Core.Print(Minus(10));
  Core.Print(Minus(Plus(10)));
}
