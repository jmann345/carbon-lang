// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// KNOWN-FAIL: LINK-FAIL the name of a lambda at file scope depends on the order of the files in the command
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//
// A library gives a lambda a name, and another file calls it.

import Core library "io";
import library "a";

fn Run() {
  Core.Print(F());
}
