// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL a choice alternative cannot carry a class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   3
//   40
//   43
//   7
//   1
//
// A choice can carry a class without a destructor, whose `Core.Copy` copies its
// fields, and a class without fields. A copy is independent of the original:
// writing through a `ref` binding changes only one of them.

import Core library "io";

class Point {
  var x: i32;
  var y: i64;
  impl as Core.Copy { fn Op(self) -> Self { return {.x = self.x, .y = self.y}; } }
}
class Unit { impl as Core.Copy { fn Op(unused self) -> Self { return {}; } } }
choice Shape { Dot(at: Point), Line(from: Point, to: Point), Nothing(unit: Unit) }

fn MakePoint(x: i32) -> Point { return {.x = x, .y = 4}; }
fn MakeUnit() -> Unit { return {}; }
fn Show(shape: Shape) {
  match (shape) {
    case .Dot(at: Point) => { Core.Print(at.x); }
    case .Line(from: Point, to: Point) => { Core.Print((from.y as i32) * 10 + to.x); }
    case .Nothing(_: Unit) => { Core.Print(1); }
  }
}
fn Run() {
  var a: Shape = Shape.Dot(MakePoint(3));
  var b: Shape = a; Show(a);
  match (b) { case .Dot(ref at: Point) => { at.x = 40; } default => {} }
  Show(a);
  Show(b);
  b = Shape.Line(MakePoint(2), MakePoint(3)); Show(b);
  b = Shape.Dot(MakePoint(7)); Show(b);
  b = Shape.Nothing(MakeUnit()); Show(b);
}
