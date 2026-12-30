// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH the arguments of a pack are converted after the last one
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   13
//   4
//
// The first argument is converted to a new value before Bump changes the field.

import Core library "io";

class Cell { var n: i32; }
fn Bump(ref c: Cell) -> i32 {
  c.n = 18;
  return 4;
}
fn Show(... each n: i64) { ... Core.Print((each n) as i32); }

fn Run() {
  var cell: Cell = {.n = 13};
  Show(cell.n, Bump(ref cell));
}
