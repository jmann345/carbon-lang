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
//   20
//   -12
//   -2
//   -11
//   -1
//   90
//   1
//   11
//   2
//   12
//   23
//   26
//   -2
//   -103
//   -12
//   -11
//   -1
//
// The first conversion reads an existing variable. The second reads a
// temporary source. If the initializer fails, destroy the two
// finished fields and that source in reverse completion order. A complete
// local variable outlives its initializer temporaries (ownership rule 2).
// On both paths, origin is destroyed last.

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

fn Attempt(n: i32) -> Core.Optional(i32) {
  var origin: Source = Make(1);
  var p: Pair = {.left = origin, .right = Make(2), .key = Probe(n)?};
  Core.Print(p.left.id + p.right.id + p.key);
  return Core.Optional(i32).Some(p.key);
}

fn Run() {
  Attempt(0);
  Core.Print(90);
  Attempt(3);
}
