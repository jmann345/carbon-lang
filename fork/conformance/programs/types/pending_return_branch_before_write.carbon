// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   38
//   35
//   38
//   35
//
// The first element is evaluated in the predecessor of both arms. The
// selected arm mutates the cell before control reaches the return block.

import Core library "io";

class Cell { var n: i32; }

fn Step(ref c: Cell, delta: i32) -> i32 {
  c.n += delta;
  return c.n;
}

fn Explicit(large: bool) -> (i32, i32) {
  var c: Cell = {.n = 3};
  return (c.n, if large then Step(ref c, 5) else Step(ref c, 2));
}

fn Deduced(large: bool) -> auto {
  var c: Cell = {.n = 3};
  return (c.n, if large then Step(ref c, 5) else Step(ref c, 2));
}

fn Show(pair: (i32, i32)) { Core.Print(10 * pair.0 + pair.1); }

fn Run() -> i32 {
  Show(Explicit(true));
  Show(Explicit(false));
  Show(Deduced(true));
  Show(Deduced(false));
  return 0;
}
