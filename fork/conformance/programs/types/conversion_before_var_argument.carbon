// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   107
//
// The first conversion writes 7 before the second argument takes its copy.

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

fn Two(a: W, var b: i32) -> i32 { return 100 * a.v + b; }

fn Run() -> i32 {
  var t: Ticket = {.n = 3};
  var s: Source = {.p = &t.n};
  Core.Print(Two(s, t.n));
  return 0;
}
