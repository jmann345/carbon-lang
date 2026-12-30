// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   3
//   -1
//   1235
//   1
//   -1
//   0
//
// The first argument converts to Ticket 1 before the second can return
// early. On success the nested argument converts 3 before F runs. In
// either case the caller observes the result after Ticket 1 dies.

import Core library "io";

class Source { var n: i32; }

class Ticket {
  var n: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}

impl Source as Core.ImplicitAs(Ticket) {
  fn Convert(self) -> Ticket {
    Core.Print(self.n);
    return {.n = self.n};
  }
}

impl Source as Core.ImplicitAs(i32) {
  fn Convert(self) -> i32 {
    Core.Print(self.n);
    return self.n;
  }
}

fn F(t: Ticket, k: i32, pair: (i32, i32)) -> i32 {
  return 1000 * t.n + 100 * k + 10 * pair.0 + pair.1;
}

fn Attempt(o: Core.Optional(i32)) -> Core.Optional(i32) {
  var a: Source = {.n = 1};
  var b: Source = {.n = 3};
  let total: i32 = F(a, o?, (b, 5));
  return Core.Optional(i32).Some(total);
}

fn Show(result: Core.Optional(i32)) {
  if (result.HasValue()) {
    Core.Print(result.Get());
  } else {
    Core.Print(0);
  }
}

fn Run() {
  Show(Attempt(Core.Optional(i32).Some(2)));
  Show(Attempt(Core.Optional(i32).None()));
}
