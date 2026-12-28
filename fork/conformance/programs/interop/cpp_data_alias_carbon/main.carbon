// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// KNOWN-FAIL: COMPILE-FAIL the importer cannot load the C++ declaration without a direct Cpp import
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   23
//
// A Carbon-only importer reaches the same C++ variable through its alias.

import Core library "io";
import library "source";

fn Run() {
  Core.Print(Shared);
  Shared = 23;
  Core.Print(ReadInSource());
}
