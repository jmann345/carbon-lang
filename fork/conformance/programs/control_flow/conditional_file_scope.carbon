// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: conditions
// KNOWN-FAIL: COMPILE-FAIL file-scope conditionals are not yet supported
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   17
//   23
//
// A file-scope conditional has no function cleanup scope. Its nested
// operands must leave the next conditional's bookkeeping untouched.

import Core library "io";

let selected: i32 = if true and (false or true) then 17 else 19;
var fallback: i32 = if false then 21 else 23;

fn Run() {
  Core.Print(selected);
  Core.Print(fallback);
}
