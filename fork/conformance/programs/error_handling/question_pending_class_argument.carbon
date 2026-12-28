// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// KNOWN-FAIL: OUTPUT-MISMATCH early return destroys Read's argument before the completed literal
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   100
//   1
//   2
//   -1
//   -2
//   200
//   1
//   2
//   -1
//   -2
//
// The literal finishes after Read returns. Its object field should be
// destroyed before Read's argument even when the later Find returns None.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
fn Make(id: i32) -> Object {
  Core.Print(id);
  return {.id = id};
}
class Inner { var object: Object; var k: i32; }
fn Read(unused x: Object, k: i32) -> i32 { return k; }
fn UseInner(unused x: Inner, unused k: i32) {}
fn Find(id: i32) -> Core.Optional(i32) {
  if (id > 3) { return Core.Optional(i32).Some(id); }
  return Core.Optional(i32).None();
}

fn Case(id: i32) -> Core.Optional(i32) {
  UseInner({.object = Make(1), .k = Read(Make(2), 5)}, Find(id)?);
  return Core.Optional(i32).None();
}

fn Run() -> i32 {
  Core.Print(100);
  Case(5);
  Core.Print(200);
  Case(2);
  return 0;
}
