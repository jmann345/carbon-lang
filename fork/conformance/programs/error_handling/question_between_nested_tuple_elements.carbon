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
// Converting the first element creates Ticket 1 before the optional is
// examined. Only success converts the nested element 3. Both paths
// destroy Ticket 1 before the caller observes the result.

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

fn Attempt(o: Core.Optional(i32)) -> Core.Optional(i32) {
  var a: Source = {.n = 1};
  var b: Source = {.n = 3};
  let t: (Ticket, i32, (i32, i32)) = (a, o?, (b, 5));
  let total: i32 = 1000 * t.0.n + 100 * t.1 + 10 * t.2.0 + t.2.1;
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
