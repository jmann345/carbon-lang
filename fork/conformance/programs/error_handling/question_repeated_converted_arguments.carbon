// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   11
//   20
//   -11
//   -1
//   90
//   1
//   11
//   23
//   2
//   12
//   20
//   -12
//   -2
//   -11
//   -1
//   91
//   1
//   11
//   23
//   2
//   12
//   24
//   30
//   -12
//   -2
//   -11
//   -1
//
// Each Make constructs a source. Conversion gives its target an ID ten
// higher. The first pair is live at both exits. Only the second exit and
// normal completion need to destroy the second pair.
// The sum 30 shows that the call received all four values.

import Core library "io";

class Source {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
class Target {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
fn Make(id: i32) -> Source {
  Core.Print(id);
  return {.id = id};
}
impl Source as Core.ImplicitAs(Target) {
  fn Convert(self) -> Target {
    Core.Print(self.id + 10);
    return {.id = self.id + 10};
  }
}

fn Probe(n: i32) -> Core.Optional(i32) {
  Core.Print(20 + n);
  if (n > 0) { return Core.Optional(i32).Some(n); }
  return Core.Optional(i32).None();
}

fn Take(a: Target, x: i32, b: Target, y: i32) {
  Core.Print(a.id + x + b.id + y);
}
fn Attempt(first: i32, second: i32) -> Core.Optional(i32) {
  Take(Make(1), Probe(first)?, Make(2), Probe(second)?);
  return Core.Optional(i32).Some(1);
}

fn Run() {
  Attempt(0, 0);
  Core.Print(90);
  Attempt(3, 0);
  Core.Print(91);
  Attempt(3, 4);
}
