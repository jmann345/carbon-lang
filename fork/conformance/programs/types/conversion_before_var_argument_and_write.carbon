// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH Bump runs before the conversion writes 7
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   10712
//
// Convert writes 7. The second argument owns 7 before Bump adds 5.

import Core library "io";

class Ticket { var n: i32; }
class Source { var p: i32*; }
class W { var v: i32; }

impl Source as Core.ImplicitAs(W) {
  fn Convert(self) -> W {
    *self.p = 7;
    return {.v = 1};
  }
}

fn Bump(ref t: Ticket) -> i32 {
  t.n += 5;
  return t.n;
}

fn Three(a: W, var b: i32, c: i32) -> i32 {
  return 10000 * a.v + 100 * b + c;
}

fn Run() -> i32 {
  var t: Ticket = {.n = 3};
  var s: Source = {.p = &t.n};
  Core.Print(Three(s, t.n, Bump(ref t)));
  return 0;
}
