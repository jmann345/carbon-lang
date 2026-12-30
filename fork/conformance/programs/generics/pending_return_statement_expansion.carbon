// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   38
//   35
//   33
//   33
//
// The first return is in the expansion body. It reads 3 before Step
// changes it. A missing match or an empty pack takes the ordinary return.

import Core library "io";

class Cell { var n: i32; }

fn Step(ref c: Cell, delta: i32) -> i32 {
  c.n += delta;
  return c.n;
}

fn First(target: i32, ... each n: i32) -> auto {
  var c: Cell = {.n = 3};
  ... if (each n == target) {
    return (c.n, Step(ref c, each n));
  }
  return (c.n, c.n);
}

fn Show(p: (i32, i32)) { Core.Print(10 * p.0 + p.1); }

fn Run() -> i32 {
  Show(First(5, 1, 5, 9));
  Show(First(2, 2, 5));
  Show(First(7, 4, 5));
  Show(First(1));
  return 0;
}
