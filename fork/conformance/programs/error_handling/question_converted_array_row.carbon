// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   11
//   2
//   12
//   3
//   13
//   20
//   -13
//   -3
//   -12
//   -11
//   -2
//   -1
//   90
//   1
//   11
//   2
//   12
//   3
//   13
//   24
//   4
//   14
//   50
//   -14
//   -13
//   -12
//   -11
//   -4
//   -3
//   -2
//   -1
//
// On failure only the first row of the array is complete. Its two targets
// die together before either source, after target 13 and its source.
// On success all four targets end with the outer array, before any source.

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

fn Take(rows: array(array(Target, 2), 2)) {
  Core.Print(rows[0][0].id + rows[0][1].id + rows[1][0].id + rows[1][1].id);
}
fn Attempt(n: i32) -> Core.Optional(i32) {
  Take(((Make(1), Make(2)), (Make(3), Make(Probe(n)?))));
  return Core.Optional(i32).Some(1);
}

fn Run() {
  Attempt(0);
  Core.Print(90);
  Attempt(4);
}
