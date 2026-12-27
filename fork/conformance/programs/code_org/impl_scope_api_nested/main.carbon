// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   27
//
// The private outer class belongs to the API. Both callers reach the
// same non-instance function, defined in a different implementation file.

import Core library "io";
import library "shared";

fn Run() {
  Core.Print(FromSibling(4));
  Core.Print(FromApi(9));
}
