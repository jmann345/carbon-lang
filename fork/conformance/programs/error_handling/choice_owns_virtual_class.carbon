// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL a choice alternative cannot carry a class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   40
//   4
//   2
//   1
//   0
//
// A payload whose class has a virtual function keeps its dynamic type and its
// fields when the choice is copied and assigned: a call through a pointer to the
// base class finds the override. The last three numbers are the live objects.

import Core library "io";

base class Shape {
  var live: i32*;
  virtual fn Sides(unused self) -> i32 { return 0; }
}
class Square {
  extend base: Shape;
  var sides: i32;
  override fn Sides(self) -> i32 { return self.sides; }
  impl as Core.Copy {
    fn Op(self) -> Self {
      ++*self.live;
      return {.base = {.live = self.live}, .sides = self.sides};
    }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { --*self.live; } }
}
choice Item { Full(square: Square), Number(a: i64, b: i64), Empty }
fn Full(sides: i32, live: i32*) -> Item {
  ++*live;
  var square: Square = {.base = {.live = live}, .sides = sides};
  return Item.Full(square);
}
fn Call(shape: Shape*) -> i32 { return shape->Sides(); }
fn Sides(ref item: Item) -> i32 {
  match (item) {
    case .Full(ref square: Square) => { return Call(&square); }
    default => { return 0; }
  }
}

fn Test(live: i32*) {
  var a: Item = Full(4, live);
  var b: Item = a; Core.Print(Sides(ref b));
  a = Full(40, live); Core.Print(Sides(ref a));
  Core.Print(Sides(ref b));
  Core.Print(*live);
  a = Item.Number(1, 2);
  Core.Print(*live);
}
fn Run() { var live: i32 = 0; Test(&live); Core.Print(live); }
