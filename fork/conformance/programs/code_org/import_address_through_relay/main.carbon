// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// KNOWN-FAIL: COMPILE-FAIL importing the alias reaches an unhandled AddrOf
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   13
//   19
//   23
//   29
//
// Import the variable first. An address imported through another library
// and one formed there must still reach its original definition.

import Core library "io";
import library "owner";
import library "relay";

fn Run() {
  Core.Print(count);
  *Original = 19;
  Core.Print(*Forwarded);
  *Forwarded = 23;
  Core.Print(*Again);
  *Again = 29;
  Core.Print(Read());
}
