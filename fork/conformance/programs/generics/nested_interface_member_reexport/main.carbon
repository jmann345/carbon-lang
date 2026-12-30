// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   23
//   11
//   11
//   23
//
// Both aliases name the same member declaration. Each must select the
// impl for the enclosing arguments used when the alias was declared.

import Core library "io";
import library "relay";
import library "base";

fn Run() {
  Core.Print(Item.(BoolId)());
  Core.Print(Item.(Outer(i32).Key.Id)());
  Core.Print(Item.(IntId)());
  Core.Print(Item.(Outer(bool).Key.Id)());
}
