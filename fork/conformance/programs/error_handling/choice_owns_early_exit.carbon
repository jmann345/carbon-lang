// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL a choice alternative cannot carry a class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   0
//   11
//   0
//   0
//   4
//   0
//
// Leaving a scope early destroys the payload of each choice in it once: by
// `return`, `continue`, `break`, and `return` from an arm of a `match` that has a
// copy of the payload. The numbers count the live objects, but 11 is id 1 with
// one object, and 4 is the id that the arm returns.

import Core library "io";

class Object {
  var id: i32;
  var live: i32*;
  impl as Core.Copy {
    fn Op(self) -> Self { ++*self.live; return {.id = self.id, .live = self.live}; }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { --*self.live; self.id = -1; } }
}
fn Make(id: i32, live: i32*) -> Object { ++*live; return {.id = id, .live = live}; }
choice Item { Full(object: Object), Number(n: i64, m: i64), Empty }
fn Full(id: i32, live: i32*) -> Item { return Item.Full(Make(id, live)); }

fn Return(live: i32*) -> i32 {
  var unused a: Item = Full(1, live);
  if (true) { var unused b: Item = Full(2, live); return *live; }
  return -1;
}
fn Loop(live: i32*) {
  for (i: i32 in Core.Range(5)) {
    var unused item: Item = Full(i, live);
    if (i == 0) { continue; }
    if (i == 2) { break; }
    Core.Print(i * 10 + *live);
  }
  Core.Print(*live);
}
fn Arm(live: i32*) -> i32 {
  var item: Item = Full(4, live);
  match (item) {
    case .Full(var object: Object) => { return object.id; }
    default => { return 0; }
  }
}
fn Run() {
  var live: i32 = 0;
  Core.Print(Return(&live));
  Core.Print(live);
  Loop(&live); Core.Print(live);
  Core.Print(Arm(&live));
  Core.Print(live);
}
