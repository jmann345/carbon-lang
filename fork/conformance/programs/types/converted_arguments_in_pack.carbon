// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   2
//   3
//   3
//   4
//   4
//
// The elements of a pack that need a conversion call of their own are read after
// the conversions of the elements before them, also with a trailing comma and
// with a parameter after the pack.

import Core library "io";

class Cell { var n: i32; }
class Reader { var c: Cell*; }
impl Reader as Core.ImplicitAs(i64) {
  fn Convert(self) -> i64 {
    self.c->n = self.c->n + 1;
    return self.c->n;
  }
}

fn Show(... each a: i64) { ... Core.Print((each a) as i32); }
fn ShowBefore(... each a: i64, unused k: i32) {
  ... Core.Print((each a) as i32);
}

fn Run() {
  var c: Cell = {.n = 1};
  let r: Reader = {.c = &c};
  Show(r, c.n,);
  Show(r, c.n);
  ShowBefore(r, c.n, 5);
}
