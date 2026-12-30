// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// KNOWN-FAIL: COMPILE-FAIL importing the alias reaches an unhandled AddrOf
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   7
//   11
//   45
//
// Class, tuple and struct projections must each select the right
// subobject of the same library variable.

import Core library "io";
import library "objects";

fn Run() {
  Core.Print(*First);
  Core.Print(*SecondOfPair);
  Core.Print(*Number);
  *First = 4;
  *SecondOfPair = 13;
  *Number = 23;
  Core.Print(Total());
}
