// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   -11
//   10
//   -18
//   28
//   20
//   -28
//   21
//   -21
//   20
//   -28
//
// The type of the temporary depends on Tag. Its destructor runs after
// the print that uses its number. The named object lives past both prints
// even when the condition selects it.

import Core library "io";

class Item(Tag: i32) {
  var n: i32;
  fn Read(self) -> i32 { return Tag + self.n; }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(Tag + self.n)); }
  }
}

fn Make(generic Tag: i32) -> Item(Tag) { return {.n = 1}; }
fn Show(generic Tag: i32, fresh: bool) {
  var named: Item(Tag) = {.n = 8};
  Core.Print(if fresh then Make(Tag).Read() else named.Read());
  Core.Print(Tag);
}

fn Run() -> i32 {
  Show(10, true);
  Show(20, false);
  Show(20, true);
  return 0;
}
