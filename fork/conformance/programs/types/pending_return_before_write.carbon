// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   38
//   38
//   38
//
// All three functions read 3 before Bump writes 8. Deducing the return
// type leaves the order of the two elements unchanged.

import Core library "io";

class Cell { var n: i32; }

fn Bump(ref c: Cell) -> i32 {
  c.n += 5;
  return c.n;
}

fn Explicit(ref c: Cell) -> (i32, i32) {
  return (c.n, Bump(ref c));
}

fn Deduced(ref c: Cell) -> auto {
  return (c.n, Bump(ref c));
}

fn Terse(ref c: Cell) => (c.n, Bump(ref c));

fn Show(pair: (i32, i32)) { Core.Print(10 * pair.0 + pair.1); }

fn Run() -> i32 {
  var c: Cell = {.n = 3};
  Show(Explicit(ref c));
  c.n = 3;
  Show(Deduced(ref c));
  c.n = 3;
  Show(Terse(ref c));
  return 0;
}
