// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL a choice alternative cannot carry a class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   21
//   32
//   21
//   0
//   41
//   0
//   61
//   0
//
// A value binding and a `ref` binding of a payload are the object in the choice, and
// a `var` binding is a copy that the end of the arm destroys. The payload of a
// temporary lives until the end of the arm; a destroyed object has the id -1.
// Each number is id * 10 + the count of live objects.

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
fn Show(item: Item, live: i32*) {
  match (item) {
    case .Full(object: Object) => { Core.Print(object.id * 10 + *live); }
    case .Number(_: i64, _: i64) => { Core.Print(800 + *live); }
    case .Empty => { Core.Print(900 + *live); }
  }
}

fn Test(live: i32*) {
  var item: Item = Full(1, live);
  match (item) { case .Full(o: Object) => { Core.Print(o.id * 10 + *live); } default => {} }
  match (item) { case .Full(ref object: Object) => { object.id = 2; } default => {} }
  Show(item, live);
  match (item) { case .Full(var o: Object) => { o.id = 3; Core.Print(o.id * 10 + *live); } default => {} }
  Show(item, live);
}
fn Match(live: i32*) {
  match (Full(4, live)) { case .Full(o: Object) => { Core.Print(o.id * 10 + *live); } default => {} }
}
fn Else(live: i32*) {
  let .Full(object: Object) = Full(6, live) else { return; }
  Core.Print(object.id * 10 + *live);
}
fn Run() {
  var live: i32 = 0;
  Test(&live); Core.Print(live);
  Match(&live); Core.Print(live);
  Else(&live); Core.Print(live);
}
