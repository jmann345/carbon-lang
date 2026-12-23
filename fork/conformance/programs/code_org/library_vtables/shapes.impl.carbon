// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "shapes";

fn Shape.Scaled(self, by: i32) -> i32 { return self.sides * by; }

class Hidden {
  extend base: Shape;
  override fn Sides(unused self) -> i32 { return 50; }
}

var hidden: Hidden = {.base = {.sides = 0}};
fn GetHidden() -> Hidden* { return &hidden; }
fn SidesOfHidden(hidden: Hidden*) -> i32 {
  let shape: Shape* = hidden;
  return shape->Sides();
}
