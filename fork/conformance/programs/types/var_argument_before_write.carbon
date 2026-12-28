// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH the var parameter takes its copy after Bump
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2003
//   38
//   8
//
// The first parameter owns an i32 initialized before the next argument.

import Core library "io";

class Ticket { var n: i32; }

fn Bump(ref t: Ticket) -> i32 {
  Core.Print(2000 + t.n);
  t.n += 5;
  return t.n;
}

fn F(var before: i32, after: i32) -> i32 { return 10 * before + after; }

fn Run() -> i32 {
  var t: Ticket = {.n = 3};
  Core.Print(F(t.n, Bump(ref t)));
  Core.Print(t.n);
  return 0;
}
