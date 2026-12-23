// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// KNOWN-FAIL: OUTPUT-MISMATCH the early return of `?` does not destroy an object that the same expression made before it, such as an earlier argument of a call
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1007
//   2
//   1007
//   3
//   1008
//
// The early return of `?` runs the cleanup that a `return` in its place would
// run (docs/design/error_handling.md, "Semantics and desugaring"). The object
// that `Make` returned exists at that point, so it is destroyed.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(1000 + self.id); }
  }
}
fn Make(id: i32) -> Object { return {.id = id}; }

fn Find(id: i32) -> Core.Optional(i32) {
  if (id > 3) { return Core.Optional(i32).Some(id); }
  return Core.Optional(i32).None();
}

fn Use(unused object: Object, unused id: i32) {}
fn MakeArgument(id: i32) -> Core.Optional(i32) {
  Use(Make(7), Find(id)?);
  return Core.Optional(i32).None();
}

class Pair {
  var first: Object;
  var second: Object;
}
fn MakeField(id: i32) -> Core.Optional(i32) {
  var unused pair: Pair = {.first = Make(8), .second = Make(Find(id)?)};
  return Core.Optional(i32).None();
}

fn Run() -> i32 {
  Core.Print(1);
  MakeArgument(5);
  Core.Print(2);
  MakeArgument(2);
  Core.Print(3);
  MakeField(2);
  return 0;
}
