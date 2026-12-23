// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

base class Shape {
  var sides: i32;
  virtual fn Sides(self) -> i32 { return self.sides; }
  virtual fn Scaled(self, by: i32) -> i32;
}

namespace Flat;
base class Flat.Shape {
  virtual fn Sides(unused self) -> i32 { return 20; }
}

// The implementation file defines this class.
class Hidden;
fn GetHidden() -> Hidden*;
fn SidesOfHidden(hidden: Hidden*) -> i32;

// Two functions can have a class of the same name.
fn SidesInFunction() -> i32 {
  class Local {
    extend base: Shape;
    override fn Sides(unused self) -> i32 { return 30; }
  }
  var local: Local = {.base = {.sides = 0}};
  let shape: Shape* = &local;
  return shape->Sides();
}
fn ScaledInFunction() -> i32 {
  class Local {
    extend base: Shape;
    override fn Scaled(self, by: i32) -> i32 { return self.base.sides - by; }
  }
  var local: Local = {.base = {.sides = 41}};
  let shape: Shape* = &local;
  return shape->Scaled(1);
}

let offset: i32 = SidesInFunction();
var global: Shape = {.sides = 5};
