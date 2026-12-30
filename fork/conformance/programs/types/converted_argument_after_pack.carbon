// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   2
//
// An argument after a pack that needs a conversion call of its own is read after
// the conversions of the pack's arguments.

import Core library "io";

class Cell { var n: i32; }
class Reader { var c: Cell*; }
impl Reader as Core.ImplicitAs(i32) {
  fn Convert(self) -> i32 {
    self.c->n = self.c->n + 1;
    return self.c->n;
  }
}

fn Show(... each a: i32, b: i64, unused k: i32) {
  ... Core.Print(each a);
  Core.Print(b as i32);
}
fn Run() {
  var c: Cell = {.n = 1};
  let r: Reader = {.c = &c};
  Show(r, c.n, 5);
}
