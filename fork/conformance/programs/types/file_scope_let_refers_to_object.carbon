// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   105
//   106
//   107
//   107
//   4
//   5
//   6
//
// The value of a class is a reference to an object, also that of a `let` at file
// scope: the object is not copied, it is there before its initializer runs, as a
// `var` is, and it is not destroyed, as a `var` at file scope is not.

import Core library "io";

base class Shape {
  var id: i32;
  virtual fn Area(self: Self) -> i32 { return self.id; }
}

class Box {
  extend base: Shape;
  var extra: i32;
  override fn Area(self: Self) -> i32 { return self.id + self.extra; }
}

fn MakeBox(id: i32) -> Box { return {.base = {.id = id}, .extra = 100}; }

// Runs before the initializer of `shape`, so it reads the 0 that the object
// starts with.
fn IdOfShape() -> i32;
let early: i32 = IdOfShape();

// A value of the base class refers to the part of the whole object, so a virtual
// call finds the override and the field that it reads.
let shape: Shape = MakeBox(5);
var box: Box = MakeBox(6);
let shape_of_box: Shape = box;
let shape_in_tuple: (Shape, i32) = (MakeBox(7), 1);
let element: Shape = shape_in_tuple.0;

fn IdOfShape() -> i32 { return shape.id; }

class Noisy {
  var id: i32;
  var other: i64;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(1000 + self.id); }
  }
}

fn MakeNoisy(id: i32) -> Noisy { return {.id = id, .other = 100}; }

let noisy: Noisy = MakeNoisy(4);
let noisy_in_tuple: (Noisy, i32) = (MakeNoisy(5), 1);
// Nothing refers to this object after its field is read.
let noisy_id: i32 = MakeNoisy(6).id;

fn Run() -> i32 {
  Core.Print(early);
  Core.Print(shape.Area());
  Core.Print(shape_of_box.Area());
  Core.Print(shape_in_tuple.0.Area());
  Core.Print(element.Area());
  Core.Print(noisy.id);
  Core.Print(noisy_in_tuple.0.id);
  Core.Print(noisy_id);
  return 0;
}
