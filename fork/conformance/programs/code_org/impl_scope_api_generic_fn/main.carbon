// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   55
//   15
//
// Each file calls the API's generic function with its own class W. The two
// specifics are different functions. Sum is recursive, so that inlining can't
// hide which one a call reaches.

import Core library "io";
import library "sum";

fn Run() {
  Core.Print(CallFirst());
  Core.Print(CallSecond());
}
