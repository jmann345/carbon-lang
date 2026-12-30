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
//   80
//   90
//   -80
//   -1
//   100
//   37
//   -100
//   -19
//   -18
//   95
//   1
//   11
//   2
//   12
//   23
//   -2
//   -1
//   103
//   23
//   -103
//   -12
//   -11
//
// On failure, the two finished fields must leave the return slot before
// FromBreak fills it again. Source 2 was made after field 11, so it also
// dies before the slot is reused. Source 1 outlives FromBreak and its
// converted error (80). Only a complete Outcome runs its own destructor.
// On success, both sources die before the caller sees the original fields.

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

class Error {
  var code: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(80 + self.code)); }
  }
}
impl i32 as Core.ImplicitAs(Error) {
  fn Convert(self) -> Error {
    Core.Print(80 + self);
    return {.code = self};
  }
}

class Outcome {
  var left: Target;
  var right: Target;
  var key: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(100 + self.key)); }
  }
}
impl Outcome as Core.Try where .ContinueType = i32 and .BreakType = Error {
  fn Branch(self) -> Core.ControlFlow(i32, Error);
  fn FromBreak(e: Error) -> Self {
    Core.Print(90 + e.code);
    return {.left = {.id = 18}, .right = {.id = 19}, .key = e.code};
  }
}

fn Probe(n: i32) -> Core.Result(i32, i32) {
  Core.Print(20 + n);
  if (n > 0) { return Core.Result(i32, i32).Success(n); }
  return Core.Result(i32, i32).Failure(n);
}
fn Build(n: i32) -> Outcome {
  return {.left = Make(1), .right = Make(2), .key = Probe(n)?};
}
fn Show(x: Outcome) {
  Core.Print(100 + x.key);
  Core.Print(x.left.id + x.right.id);
}

fn Run() {
  Show(Build(0));
  Core.Print(95);
  Show(Build(3));
}
