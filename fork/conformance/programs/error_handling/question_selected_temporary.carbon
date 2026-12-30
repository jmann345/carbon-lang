// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// KNOWN-FAIL: OUTPUT-MISMATCH the selected by-copy source loses its destructor
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   60
//   -2
//   -1
//   9
//   0
//   -9
//   1
//   3
//   60
//   -3
//   37
//   -1
//   5
//   60
//   -5
//   5
//   60
//   57
//   -5
//   90
//   4
//   40
//   -4
//   90
//
// A break in Build destroys Read's selected argument, then the first field
// of the unfinished result, before FromBreak reuses its storage. On success
// that field belongs to the caller. In InsideArm the break precedes the end
// of the arm, so only its pending argument exists on that path.

import Core library "io";

class Token {
  adapt i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(self as i32)); }
  }
}
fn Make(id: i32) -> Token {
  Core.Print(id);
  return (id + 0) as Token;
}
fn Find(ok: bool) -> Core.Optional(i32) {
  Core.Print(60);
  if (ok) { return Core.Optional(i32).Some(7); }
  return Core.Optional(i32).None();
}
fn Read(x: Token, k: i32) -> i32 { return (x as i32) * 10 + k; }

class Outcome {
  var item: Token;
  var k: i32;
}
impl Outcome as Core.Try where .ContinueType = i32 and .BreakType = () {
  fn Branch(self) -> Core.ControlFlow(i32, ());
  fn FromBreak(unused b: ()) -> Self { return {.item = Make(9), .k = 0}; }
}
fn Build(left: bool, ok: bool) -> Outcome {
  return {.item = Make(1),
          .k = Read(if left then Make(2) else Make(3), Find(ok)?)};
}
fn Check(left: bool, ok: bool) {
  var result: Outcome = Build(left, ok);
  Core.Print(result.k);
}

fn InsideArm(first: bool, ok: bool) -> Core.Optional(i32) {
  Core.Print(if first then Read(Make(4), 0) else Read(Make(5), Find(ok)?));
  Core.Print(90);
  return Core.Optional(i32).None();
}

fn Run() {
  Check(true, false);
  Check(false, true);
  InsideArm(false, false);
  InsideArm(false, true);
  InsideArm(true, false);
}
