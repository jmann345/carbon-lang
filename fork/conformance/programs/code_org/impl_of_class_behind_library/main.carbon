// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// KNOWN-FAIL: COMPILE-FAIL the operator of a class that is declared before its definition is not found through a library that only imports the class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   20
//
// `class X;` and `class X {...}` declare one class (docs/design/README.md,
// "Declarations, Definitions, and Scopes"). Without the first one, this works.

import Core library "io";
import library "mid";

fn Run() {
  let x: auto = MakeInMid(10);
  Core.Print(x + x);
}
