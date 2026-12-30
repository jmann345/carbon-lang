// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// KNOWN-FAIL: COMPILE-FAIL importing the alias reaches an unhandled AddrOf
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   2
//
// The gap has no elements but aligns the last field to 64 bytes.
// Import the address itself and check its alignment and the value there.

import library "rows";

fn Run() {
  Check(Shared);
}
