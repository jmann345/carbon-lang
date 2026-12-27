// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// KNOWN-FAIL: LINK-FAIL private classes in two implementation files of one library have the same symbol
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   3
//
// Each implementation file of library "a" declares its own private W.
// Each public function must call the G defined in the same file.

import Core library "io";
import library "a";

fn Run() {
  Core.Print(CallFirst());
  Core.Print(CallSecond());
}
