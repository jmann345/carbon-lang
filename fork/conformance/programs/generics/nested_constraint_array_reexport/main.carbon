// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   11
//   13
//   21
//   11
//
// The relay names the same array type as the first call. Changing either
// enclosing argument selects a different impl for the same Item.

import Core library "io";
import library "base";
import library "relay";

class Item {}
impl Item as Key(i32, array(i32, 2)) {
  fn Id() -> i32 { return 11; }
}
impl Item as Key(i32, array(i32, 3)) {
  fn Id() -> i32 { return 13; }
}
impl Item as Key(bool, array(i32, 2)) {
  fn Id() -> i32 { return 21; }
}

fn Run() {
  Core.Print(Read(i32, array(i32, 2), Item));
  Core.Print(ReadPair(Item));
  Core.Print(Read(i32, array(i32, 3), Item));
  Core.Print(Read(bool, Pair, Item));
  Core.Print(Read(i32, Pair, Item));
}
