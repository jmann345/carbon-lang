// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL a choice alternative cannot carry a class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   21
//   531
//   800
//   51
//   900
//   561
//   800
//   82
//   81
//   81
//   0
//
// Assigning a choice destroys the old payload once and leaves a copy of the new
// one, between any two alternatives, and assigning it to itself keeps its value.
// Each number is id * 10 + the count of live objects, 500 more for `Other`; 800
// and 900 are the alternatives without an object.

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
choice Item { Full(object: Object), Other(object: Object), Number(n: i64, m: i64), Empty }
fn Full(id: i32, live: i32*) -> Item { return Item.Full(Make(id, live)); }
fn Other(id: i32, live: i32*) -> Item { return Item.Other(Make(id, live)); }
fn Show(item: Item, live: i32*) {
  match (item) {
    case .Full(object: Object) => { Core.Print(object.id * 10 + *live); }
    case .Other(object: Object) => { Core.Print(500 + object.id * 10 + *live); }
    case .Number(_: i64, _: i64) => { Core.Print(800 + *live); }
    case .Empty => { Core.Print(900 + *live); }
  }
}

fn Test(live: i32*) {
  var item: Item = Full(1, live);
  item = Full(2, live); Show(item, live);
  item = Other(3, live); Show(item, live);
  item = Item.Number(3, 3); Show(item, live);
  item = Full(5, live); Show(item, live);
  item = Item.Empty; Show(item, live);
  item = Item.Empty;
  item = Other(6, live);
  item = item; Show(item, live);
  item = Item.Number(3, 3);
  item = item; Show(item, live);
  var other: Item = Full(8, live);
  item = other; Show(item, live);
  other = Item.Empty; Show(item, live);
  let p: Item* = &item;
  *p = *p; Show(item, live);
}
fn Run() { var live: i32 = 0; Test(&live); Core.Print(live); }
