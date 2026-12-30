// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3558
//   3668
//   1234
//
// Two different pending returns initialize the same result slot.
// Its row and element addresses must be available at each first write,
// even though the array type is determined by the third path.

import Core library "io";

class Cell { var n: i32; }

fn Step(ref c: Cell, delta: i32) -> i32 {
  c.n += delta;
  return c.n;
}

fn Rows(mode: i32) -> auto {
  var c: Cell = {.n = 3};
  if (mode == 1) {
    return ((c.n, Step(ref c, 2)), (c.n, Step(ref c, 3)));
  }
  if (mode == 2) {
    return ((c.n, Step(ref c, 3)), (c.n, Step(ref c, 2)));
  }
  returned var rows: array(array(i32, 2), 2) = ((1, 2), (3, 4));
  return var;
}

fn Show(mode: i32) {
  var rows: array(array(i32, 2), 2) = Rows(mode);
  Core.Print(1000 * rows[0][0] + 100 * rows[0][1] +
             10 * rows[1][0] + rows[1][1]);
}

fn Run() -> i32 {
  Show(1);
  Show(2);
  Show(0);
  return 0;
}
