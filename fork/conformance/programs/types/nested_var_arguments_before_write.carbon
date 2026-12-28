// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// KNOWN-FAIL: OUTPUT-MISMATCH each call reads the field after its own Step
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2003
//   2005
//   3558
//   8
//
// Each Encode owns its first parameter before its second argument writes t.
// The outer tuple initializes its elements from the two results in order.

import Core library "io";

class Ticket { var n: i32; }

fn Step(ref t: Ticket, delta: i32) -> i32 {
  Core.Print(2000 + t.n);
  t.n += delta;
  return t.n;
}

fn Encode(var before: i32, var after: i32) -> i32 {
  return 10 * before + after;
}

fn Run() -> i32 {
  var t: Ticket = {.n = 3};
  var pair: (i32, i32) =
      (Encode(t.n, Step(ref t, 2)), Encode(t.n, Step(ref t, 3)));
  Core.Print(100 * pair.0 + pair.1);
  Core.Print(t.n);
  return 0;
}
