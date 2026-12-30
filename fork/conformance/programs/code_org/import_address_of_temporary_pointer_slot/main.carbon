// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   0
//   19
//   7
//
// Each file-scope var initializer gives its Row program lifetime (F-048).
// Slot names the address of a variable. Both files must see the same first
// Row, and the second initializer has its own Row.

import Core library "io";
import library "owner";

fn Same(p: i32*, q: i32*) -> i32 { return if p == q then 1 else 0; }

fn Run() {
  Core.Print(Same(*Slot, Original()));
  Core.Print(Same(*Slot, second));
  **Slot = 19;
  Core.Print(*Original());
  Core.Print(*second);
}
