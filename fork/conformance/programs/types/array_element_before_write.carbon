// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// KNOWN-FAIL: OUTPUT-MISMATCH element zero is copied after Bump
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2003
//   38
//   8
//
// The tuple initializes array element zero before the call for element one.

import Core library "io";

class Ticket { var n: i32; }

fn Bump(ref t: Ticket) -> i32 {
  Core.Print(2000 + t.n);
  t.n += 5;
  return t.n;
}

fn Run() -> i32 {
  var t: Ticket = {.n = 3};
  var pair: array(i32, 2) = (t.n, Bump(ref t));
  Core.Print(10 * pair[0] + pair[1]);
  Core.Print(t.n);
  return 0;
}
