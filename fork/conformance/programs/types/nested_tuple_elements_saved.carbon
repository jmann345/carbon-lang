// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2003
//   2005
//   3558
//   8
//
// Each variable stores one observation. The two pairs are (3, 5) and (5, 8).

import Core library "io";

class Ticket { var n: i32; }

fn Step(ref t: Ticket, delta: i32) -> i32 {
  Core.Print(2000 + t.n);
  t.n += delta;
  return t.n;
}

fn Run() -> i32 {
  var t: Ticket = {.n = 3};
  var a: i32 = t.n;
  var b: i32 = Step(ref t, 2);
  var c: i32 = t.n;
  var d: i32 = Step(ref t, 3);
  var pairs: ((i32, i32), (i32, i32)) =
      ((a, b), (c, d));
  Core.Print(1000 * pairs.0.0 + 100 * pairs.0.1 + 10 * pairs.1.0 + pairs.1.1);
  Core.Print(t.n);
  return 0;
}
