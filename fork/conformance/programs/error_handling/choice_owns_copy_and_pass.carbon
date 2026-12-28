// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL a choice alternative cannot carry a class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   12
//   13
//   12
//   52
//   53
//   14
//   85
//   0
//
// A copy of a choice has its own copy of the payload: a variable, a `var` parameter
// and a result. A `ref` parameter is the object of the caller.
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

fn ByVar(var item: Item, live: i32*) { Show(item, live); item = Item.Empty; }
fn ByRef(ref item: Item, live: i32*) { item = Full(5, live); }
fn Return(item: Item) -> Item { return item; }
fn ReturnVar(live: i32*) -> Item {
  returned var item: Item = Full(8, live); return var;
}

fn Test(live: i32*) {
  var a: Item = Full(1, live);
  var b: Item = a; Show(b, live);
  var e: Item = Item.Empty;
  var unused f: Item = e; Show(a, live);
  ByVar(a, live); Show(a, live);
  ByRef(ref b, live); Show(b, live);
  ByRef(ref e, live); Show(e, live);
  var r: Item = Return(a); Show(r, live);
  var v: Item = ReturnVar(live); Show(v, live);
}
fn Run() { var live: i32 = 0; Test(&live); Core.Print(live); }
