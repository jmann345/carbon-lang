// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   22
//
// An argument after a `?` that needs a conversion call of its own is read after
// the conversions of the arguments before it.

import Core library "io";

class Cell { var n: i32; }
class Reader { var c: Cell*; }
impl Reader as Core.ImplicitAs(i32) {
  fn Convert(self) -> i32 {
    self.c->n = self.c->n + 1;
    return self.c->n;
  }
}

fn Get() -> Core.Optional(i32) { return Core.Optional(i32).Some(7); }
fn Show(a: i32, unused k: i32, b: i64, unused n: i32) {
  Core.Print(10 * a + (b as i32));
}
fn Go() -> Core.Optional(i32) {
  var c: Cell = {.n = 1};
  let r: Reader = {.c = &c};
  Show(r, Get()?, c.n, 5);
  return Core.Optional(i32).None();
}
fn Run() { Go().HasValue(); }
