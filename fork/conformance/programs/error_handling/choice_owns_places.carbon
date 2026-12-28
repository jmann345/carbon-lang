// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL a choice alternative cannot carry a class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   900
//   0
//   32
//   31
//   0
//   41
//   52
//   51
//   0
//   61
//   62
//   61
//   0
//
// An object that holds a choice, as a field, an element of a tuple or an array, or
// a payload, copies and destroys the payload of that choice with it. Each number
// is id * 10 + the count of live objects.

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

class Holder { var item: Item; var n: i32; }
fn Field(live: i32*) {
  var holder: Holder = {.item = Full(1, live), .n = 2}; Show(holder.item, live);
  holder.item = Item.Empty; Show(holder.item, live);
}
fn Tuple(live: i32*) {
  var a: (Item, i32) = (Full(3, live), 2);
  var b: (Item, i32) = a; Show(b.0, live);
  a.0 = Item.Number(3, 3); Show(b.0, live);
}
fn Array(live: i32*) {
  var items: array(Item, 2) = (Full(4, live), Item.Empty); Show(items[0], live);
  items[1] = Full(5, live); Show(items[1], live);
  items[0] = Item.Empty; Show(items[1], live);
}
choice Outer { Inner(item: Item), Nothing }
fn Inner(live: i32*) -> Outer { return Outer.Inner(Full(6, live)); }
fn ShowInner(outer: Outer, live: i32*) {
  match (outer) { case .Inner(item: Item) => { Show(item, live); } case .Nothing => {} }
}
fn Choice(live: i32*) {
  var a: Outer = Inner(live); ShowInner(a, live);
  var b: Outer = a; ShowInner(b, live);
  a = Outer.Nothing; ShowInner(b, live);
}
fn Run() {
  var live: i32 = 0;
  Field(&live); Core.Print(live);
  Tuple(&live); Core.Print(live);
  Array(&live); Core.Print(live);
  Choice(&live); Core.Print(live);
}
