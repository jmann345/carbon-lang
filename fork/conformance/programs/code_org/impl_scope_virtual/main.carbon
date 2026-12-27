// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   122
//   34
//
// Each implementation file has its own W and D, and so its own vtables.

import Core library "io";
import library "shape";

fn Run() {
  Core.Print(CallFirst());
  Core.Print(CallSecond());
}
