// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1438
//
// The class argument needs storage before the nested fields write to it.
// After a successful `?`, z.a reads 3 before Bump changes it to 8.
// On failure, the last field and the call to Show are skipped.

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

class In { var a: i32; var b: i32; var c: i32; }
class Out { var x: In; var y: i32; var z: In; }

fn Show(o: Out) {
  Core.Print(1000 * o.x.a + 100 * o.y + 10 * o.z.a + o.z.b);
}

fn Go(k: i32) -> Core.Optional(i32) {
  var c: Cell = {.n = 3};
  Show({.x = {.a = 1, .b = 2, .c = 3},
        .y = Maybe(k)?,
        .z = {.a = c.n, .b = Bump(ref c), .c = 0}});
  return Core.Optional(i32).None();
}

fn Run() {
  Go(4).HasValue();
  Go(0).HasValue();
}
