// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// KNOWN-FAIL: COMPILE-FAIL importing the alias to a variable address reaches an unhandled AddrOf
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   23
//
// The alias denotes a pointer to the library's variable. A write through
// that pointer must be visible to a function in the library.

import Core library "io";
import library "data";

fn Run() {
  Core.Print(*P);
  *P = 23;
  Core.Print(Value());
}
