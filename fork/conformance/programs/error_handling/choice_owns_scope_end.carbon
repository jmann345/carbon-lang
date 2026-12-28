// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL a choice alternative cannot carry a class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   0
//   101
//   0
//   100
//   0
//   0
//   0
//   0
//   0
//   1
//   0
//
// The end of the scope destroys the active payload once with its own destructor,
// and nothing if the active alternative has no object. An `Object` counts 1 and a
// `Heavy` 100: each function prints the count, and `Run` prints it afterwards.

import Core library "io";

class Object {
  var id: i32;
  var live: i32*;
  impl as Core.Copy {
    fn Op(self) -> Self { ++*self.live; return {.id = self.id, .live = self.live}; }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { --*self.live; self.id = -1; } }
}
fn MakeObject(id: i32, live: i32*) -> Object { ++*live; return {.id = id, .live = live}; }
class Heavy {
  var live: i32*;
  impl as Core.Copy { fn Op(self) -> Self { *self.live += 100; return {.live = self.live}; } }
  impl as Core.DestroyImpl { fn Op(ref self) { *self.live -= 100; } }
}
fn MakeHeavy(live: i32*) -> Heavy { *live += 100; return {.live = live}; }
choice Item {
  Full(o: Object), Both(o: Object, n: i32, h: Heavy), Other(h: Heavy), Number(n: i64, m: i64), Empty
}
fn Make(kind: i32, live: i32*) -> Item {
  if (kind == 1) { return Item.Full(MakeObject(1, live)); }
  if (kind == 2) { return Item.Both(MakeObject(2, live), 7, MakeHeavy(live)); }
  if (kind == 3) { return Item.Other(MakeHeavy(live)); }
  if (kind == 4) { return Item.Number(3, 3); }
  return Item.Empty;
}
fn Hold(kind: i32, live: i32*) {
  var unused item: Item = Make(kind, live); Core.Print(*live);
}
fn HoldValue(live: i32*) {
  let unused item: Item = Make(1, live); Core.Print(*live);
}
fn Run() {
  var live: i32 = 0;
  for (kind: i32 in Core.Range(5)) {
    Hold(kind + 1, &live); Core.Print(live);
  }
  HoldValue(&live); Core.Print(live);
}
