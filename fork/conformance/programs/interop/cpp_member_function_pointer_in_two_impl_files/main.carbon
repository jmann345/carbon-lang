// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// COMPILE-ARGS: --optimize=none
// KNOWN-FAIL: OUTPUT-MISMATCH private classes in two implementation files of one library have the same symbol, and the linker keeps one function for both
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   0
//
// Each implementation file of library "a" has its own private class W. The one
// is signed and the other isn't, so only the first value is negative. The methods
// have builtin bodies, and C++ calls them through pointers.

import Core library "io";
import library "a";

fn Run() {
  Core.Print(First());
  Core.Print(Second());
}
