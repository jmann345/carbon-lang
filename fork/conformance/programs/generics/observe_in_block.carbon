// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes on an `observe` declaration in the block of an `if`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//
// `observe` is a declaration, so a block can have one.

import Core library "io";

fn Run() {
  if (true) {
    observe i32 == i32;
    Core.Print(1);
  }
}
