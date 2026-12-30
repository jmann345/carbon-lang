// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//
// The first argument is converted before the last ones, also if a `?` stands
// between them.

import Core library "io";

fn Get() -> Core.Optional(i32) { return Core.Optional(i32).Some(7); }
class Cell { var n: i32; }
class Reader { var cell: Cell*; }
impl Reader as Core.ImplicitAs(i32) {
  fn Convert(self) -> i32 {
    self.cell->n = self.cell->n + 1;
    return self.cell->n;
  }
}

fn Show(a: i64, unused k: i32, b: i32, unused n: i32) {
  Core.Print(10 * (a as i32) + b);
}

fn Go() -> Core.Optional(i32) {
  var cell: Cell = {.n = 1};
  let reader: Reader = {.cell = &cell};
  Show(cell.n, Get()?, reader, 5);
  return Core.Optional(i32).None();
}

fn Run() { Go().HasValue(); }
