// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// KNOWN-FAIL: OUTPUT-MISMATCH the tuple copies its first element after Bump
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2003
//   38
//   8
//
// The tuple variable stores the first element before evaluating Bump.

import Core library "io";

class Ticket { var n: i32; }

fn Bump(ref t: Ticket) -> i32 {
  Core.Print(2000 + t.n);
  t.n += 5;
  return t.n;
}

fn Run() -> i32 {
  var t: Ticket = {.n = 3};
  var pair: (i32, i32) = (t.n, Bump(ref t));
  Core.Print(10 * pair.0 + pair.1);
  Core.Print(t.n);
  return 0;
}
