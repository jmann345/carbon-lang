// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   122438
//
// The three rows initialize one array argument. The final row reads 3
// before Bump returns 8. A failed `?` in the middle row skips the last
// row and the call to Show.

import Core library "io";

class Cell { var n: i32; }

fn Bump(ref c: Cell) -> i32 {
  c.n += 5;
  return c.n;
}

fn Maybe(n: i32) -> Core.Optional(i32) {
  if (n > 0) { return Core.Optional(i32).Some(n); }
  return Core.Optional(i32).None();
}

fn Show(rows: array(array(i32, 2), 3)) {
  Core.Print(100000 * rows[0][0] + 10000 * rows[0][1] +
             1000 * rows[1][0] + 100 * rows[1][1] +
             10 * rows[2][0] + rows[2][1]);
}

fn Go(k: i32) -> Core.Optional(i32) {
  var c: Cell = {.n = 3};
  Show(((1, 2), (2, Maybe(k)?), (c.n, Bump(ref c))));
  return Core.Optional(i32).None();
}

fn Run() {
  Go(4).HasValue();
  Go(0).HasValue();
}
