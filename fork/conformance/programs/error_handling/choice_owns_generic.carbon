// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL a choice alternative cannot carry a class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   2
//   4
//   1
//   3
//   2
//   1
//   3
//   2
//   4
//   1
//   0
//
// A generic choice of a class owns its payload in a checked generic and in a
// template, also if the class is generic. The numbers count the live objects.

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
choice Maybe(T: type) { Some(value: T), None }
class Cell(T: Core.Copy & Core.Destroy) {
  var value: T;
  impl as Core.Copy { fn Op(self) -> Self { return {.value = self.value}; } }
}

fn Checked[T: Core.Copy & Core.Destroy](x: T, live: i32*) {
  var a: Maybe(T) = Maybe(T).Some(x);
  var b: Maybe(T) = a; Core.Print(*live);
  a = Maybe(T).None; Core.Print(*live);
  match (b) {
    case .Some(var y: T) => { var unused z: T = y; Core.Print(*live); }
    case .None => {}
  }
}
fn Template[template T: Core.Copy & Core.Destroy](x: T, live: i32*) {
  var a: Maybe(T) = Maybe(T).Some(x);
  var unused b: Maybe(T) = a; Core.Print(*live);
  a = Maybe(T).None; Core.Print(*live);
}

fn Test(live: i32*) {
  var object: Object = Make(1, live);
  Checked(object, live); Core.Print(*live);
  Template(object, live); Core.Print(*live);
}
fn TestCell(live: i32*) {
  var cell: Cell(Object) = {.value = Make(2, live)};
  Checked(cell, live); Core.Print(*live);
}
fn Run() { var live: i32 = 0; Test(&live); TestCell(&live); Core.Print(live); }
