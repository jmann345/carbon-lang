// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   12
//   1
//   11
//   20
//   -11
//   -1
//   -12
//   -2
//   90
//   2
//   12
//   1
//   11
//   23
//   20
//   -103
//   -12
//   -11
//   -1
//   -2
//   91
//   2
//   12
//   1
//   11
//   23
//   24
//   30
//   -103
//   -12
//   -11
//   -1
//   -2
//
// At the first `?`, Pair is unfinished. Its fields and the two
// sources die in reverse completion order. At the second `?` and on
// success the whole Pair dies first, with its fields in reverse declaration
// order. Writing right first makes the difference visible.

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

class Pair {
  var left: Target;
  var right: Target;
  var key: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(100 + self.key)); }
  }
}

fn Take(p: Pair, y: i32) {
  Core.Print(p.left.id + p.right.id + p.key + y);
}
fn Attempt(first: i32, second: i32) -> Core.Optional(i32) {
  Take({.right = Make(2), .left = Make(1), .key = Probe(first)?},
       Probe(second)?);
  return Core.Optional(i32).Some(1);
}

fn Run() {
  Attempt(0, 0);
  Core.Print(90);
  Attempt(3, 0);
  Core.Print(91);
  Attempt(3, 4);
}
