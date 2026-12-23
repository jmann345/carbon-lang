// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1007
//   2
//   1007
//   3
//   1008
//   4
//   1008
//
// A field or an element that is initialized when `?` returns early from the
// initializer of the whole variable is destroyed, as a `return` in its place
// would do (docs/design/error_handling.md, "Semantics and desugaring").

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

class Record {
  var object: Object;
  var count: i32;
}
fn Field(id: i32) -> Core.Optional(i32) {
  var record: Record = {.object = Make(7), .count = Find(id)?};
  return Core.Optional(i32).Some(record.count);
}
fn Element(id: i32) -> Core.Optional(i32) {
  var (unused object: Object, count: i32) = (Make(8), Find(id)?);
  return Core.Optional(i32).Some(count);
}

fn Run() -> i32 {
  Core.Print(1);
  Field(5);
  Core.Print(2);
  Field(2);
  Core.Print(3);
  Element(5);
  Core.Print(4);
  Element(2);
  return 0;
}
