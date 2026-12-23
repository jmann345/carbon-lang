// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   6
//   20
//   30
//   40
//   30
//   5
//   50
//   70
//
// The vtable of a class is defined once, in the file that defines the class: an
// api file, an implementation file, or this one. This file uses the vtables of
// the library in objects and in a class that extends one of its classes, and
// reads a runtime `let` of the library.

import Core library "io";
import library "shapes";

class Point {
  extend base: Shape;
  override fn Sides(unused self) -> i32 { return 1; }
}

fn Print(shape: Shape*) { Core.Print(shape->Sides()); }

// The library has functions with a class of this name.
fn PrintLocal() {
  base class Local {
    virtual fn Corners(unused self) -> i32 { return 70; }
  }
  var local: Local = {};
  let pointer: Local* = &local;
  Core.Print(pointer->Corners());
}

fn Run() {
  var point: Point = {.base = {.sides = 0}};
  Print(&point);
  var shape: Shape = {.sides = 2};
  let pointer: Shape* = &shape;
  Core.Print(pointer->Scaled(3));

  var flat: Flat.Shape = {};
  let flat_base: Flat.Shape* = &flat;
  Core.Print(flat_base->Sides());

  Core.Print(SidesInFunction());
  Core.Print(ScaledInFunction());
  Core.Print(offset);
  Print(&global);
  Core.Print(SidesOfHidden(GetHidden()));
  PrintLocal();
}
