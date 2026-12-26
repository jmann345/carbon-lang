// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -1
//   2
//   -2
//   3
//   4
//   -4
//   -3
//   5
//   6
//   -6
//   -5
//   7
//   -7
//   8
//   -8
//   9
//   -9
//   10
//   -10
//   11
//   -11
//   12
//   -12
//
// An object of type `partial Shape` converts to `Shape`, which sets the pointer
// to the vtable (docs/design/classes.md, "Partial class type"). That holds
// wherever the object is, and each object is destroyed once.

import Core library "io";

base class Shape {
  var sides: i32;
  fn Make(sides: i32) -> partial Self { return {.sides = sides}; }
  virtual fn Sides(self) -> i32 { return self.sides; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.sides); } }
}

class Adapter { adapt Shape; }
class Pair { var a: Shape; var b: Shape; }

base class Box(T: Core.Copy & Core.Destroy) {
  var value: T;
  virtual fn Get(self) -> T { return self.value; }
  impl as Core.DestroyImpl { fn Op(ref unused self) { Core.Print(-11); } }
}

// The function of the impl is called through one that converts the result.
interface Maker { fn Make() -> Self; }
impl Shape as Maker {
  fn Make() -> partial Shape { return {.sides = 10}; }
}

fn Print(shape: Shape) { Core.Print(shape.Sides()); }
fn PrintVar(var shape: Shape) { Core.Print(shape.Sides()); }
fn PrintPointer(shape: Shape*) { Core.Print(shape->Sides()); }

fn MakeBox[T: Core.Copy & Core.Destroy](value: T) -> partial Box(T) {
  return {.value = value};
}
// The class is known here, although its argument is not.
fn CompleteBox[T: Core.Copy & Core.Destroy](value: T) -> Box(T) {
  return MakeBox(value);
}
fn InTemplate(template T: type, sides: i32) -> T {
  return T.Make(sides);
}

fn Parameter() { Print(Shape.Make(1)); }
fn VarParameter() { PrintVar(Shape.Make(2)); }
fn Fields() {
  var pair: Pair = {.a = Shape.Make(3), .b = Shape.Make(4)};
  PrintPointer(&pair.a);
  PrintPointer(&pair.b);
}
fn Elements() {
  var pair: (Shape, Shape) = (Shape.Make(5), Shape.Make(6));
  PrintPointer(&pair.0);
  PrintPointer(&pair.1);
}
fn Converted() {
  var adapter: Adapter = Shape.Make(7) as Adapter;
  Print(adapter as Shape);
}
fn Constant() {
  var shape: const Shape = Shape.Make(8);
  Core.Print(shape.Sides());
}
fn Binding() {
  let shape: Shape = Shape.Make(9);
  Core.Print(shape.Sides());
}
fn Interface() {
  var shape: Shape = Shape.(Maker.Make)();
  PrintPointer(&shape);
}
fn Generic() {
  var box: Box(i32) = CompleteBox(11 as i32);
  let pointer: Box(i32)* = &box;
  Core.Print(pointer->Get());
}
fn Template() {
  var shape: Shape = InTemplate(Shape, 12);
  PrintPointer(&shape);
}

fn Run() -> i32 {
  Parameter();
  VarParameter();
  Fields();
  Elements();
  Converted();
  Constant();
  Binding();
  Interface();
  Generic();
  Template();
  return 0;
}
