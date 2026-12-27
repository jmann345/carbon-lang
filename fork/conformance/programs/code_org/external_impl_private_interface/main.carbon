// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Libraries
// KNOWN-FAIL: LINK-FAIL a method implementing a private interface can collide with one in another library
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   3
//
// Each library implements its own private Op for the same public type.

import Core library "io";
import library "a";
import library "b";

fn Run() {
  Core.Print(CallA());
  Core.Print(CallB());
}
