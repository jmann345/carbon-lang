// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// KNOWN-FAIL: OUTPUT-MISMATCH the first field is copied after Bump
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2003
//   38
//   8
//
// Initializing the first field copies 3 before Bump writes 8.

import Core library "io";

class Ticket { var n: i32; }

fn Bump(ref t: Ticket) -> i32 {
  Core.Print(2000 + t.n);
  t.n += 5;
  return t.n;
}

fn Run() -> i32 {
  var t: Ticket = {.n = 3};
  var pair: {.before: i32, .after: i32} =
      {.before = t.n, .after = Bump(ref t)};
  Core.Print(10 * pair.before + pair.after);
  Core.Print(t.n);
  return 0;
}
