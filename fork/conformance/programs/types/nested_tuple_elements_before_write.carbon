// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// KNOWN-FAIL: OUTPUT-MISMATCH both inner tuples read the field after the second Step
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2003
//   2005
//   3558
//   8
//
// Each inner tuple copies its first field before its own Step. The second
// tuple starts after the first Step changes 3 to 5.

import Core library "io";

class Ticket { var n: i32; }

fn Step(ref t: Ticket, delta: i32) -> i32 {
  Core.Print(2000 + t.n);
  t.n += delta;
  return t.n;
}

fn Run() -> i32 {
  var t: Ticket = {.n = 3};
  var pairs: ((i32, i32), (i32, i32)) =
      ((t.n, Step(ref t, 2)), (t.n, Step(ref t, 3)));
  Core.Print(1000 * pairs.0.0 + 100 * pairs.0.1 + 10 * pairs.1.0 + pairs.1.1);
  Core.Print(t.n);
  return 0;
}
