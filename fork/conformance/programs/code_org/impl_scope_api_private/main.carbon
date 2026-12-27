// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   31
//   32
//
// The API declares AddOffset private. Its definition has two callers
// in other files of the library and must remain linkable by both.

import Core library "io";
import library "offset";

fn Run() {
  Core.Print(FromApi(1));
  Core.Print(FromSibling(2));
}
