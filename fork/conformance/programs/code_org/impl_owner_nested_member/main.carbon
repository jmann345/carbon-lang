// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   16
//   26
//   42
//   31
//
// The selected default function type occurs in the interface argument.
// The receiver class and member spellings are identical for both impls.

import Core library "io";
import library "owner";

fn Run() {
  let row: Outer.Row = {.n = 6};
  Core.Print(row.(Label(typeof(Token.(Op.Get))).Read)());
  Core.Print(row.(Label(i32).Read)());
  Core.Print(Outer.Row.(Label(i32).Tag)());
  Core.Print(Outer.Row.(Label(typeof(Token.(Op.Get))).Tag)());
}
