// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL a choice alternative cannot carry a class in a tuple or struct
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   4
//   13
//   2
//   0
//
// A payload that is a tuple or a struct with an object in it is copied and
// destroyed element by element. The numbers count the live objects: the one of
// `Test` and one for each choice with a copy; 13 is id 1 with three objects.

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
choice Item { Tuple(t: (Object, i32)), Struct(s: {.n: i32, .t: (i32, Object)}), Empty }
fn Tuple(o: Object) -> Item { return Item.Tuple((o, 5)); }
fn Struct(o: Object) -> Item { return Item.Struct({.n = 6, .t = (7, o)}); }

fn Test(live: i32*) {
  var object: Object = Make(1, live);
  var a: Item = Tuple(object); Core.Print(*live);
  var b: Item = a;
  var c: Item = Struct(object); Core.Print(*live);
  b = Item.Empty;
  match (a) {
    case .Tuple(t: (Object, i32)) => { Core.Print(t.0.id * 10 + *live); }
    default => {}
  }
  a = c;
  c = b;
  a = Struct(object); Core.Print(*live);
}
fn Run() { var live: i32 = 0; Test(&live); Core.Print(live); }
