// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3558
//   3668
//
// The first return of Outer awaits deduction while Inner is checked.
// Each tuple in each function captures its own starting value.

import Core library "io";

class Cell { var n: i32; }

fn Step(ref c: Cell, delta: i32) -> i32 {
  c.n += delta;
  return c.n;
}

fn Outer(ref c: Cell, first: bool) -> auto {
  if (first) {
    return {.a = (c.n, Step(ref c, 2)), .b = (c.n, Step(ref c, 3))};
  }
  fn Inner(ref other: Cell) -> auto {
    return {.a = (other.n, Step(ref other, 3)),
            .b = (other.n, Step(ref other, 2))};
  }
  return Inner(ref c);
}

fn Show(p: {.a: (i32, i32), .b: (i32, i32)}) {
  Core.Print(1000 * p.a.0 + 100 * p.a.1 + 10 * p.b.0 + p.b.1);
}

fn Run() -> i32 {
  var c: Cell = {.n = 3};
  Show(Outer(ref c, true));
  c.n = 3;
  Show(Outer(ref c, false));
  return 0;
}
