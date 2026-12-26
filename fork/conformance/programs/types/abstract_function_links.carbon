// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//   4
//
// A program that defines an abstract class with an abstract function links
// and runs, and a call through a pointer to the abstract class reaches the
// derived class's override (docs/design/classes.md, "Abstract classes"). The
// object is a global, which is never destroyed.

import Core library "io";

abstract class Shape {
  var id: i32;
  abstract fn Area(self) -> i32;
  virtual fn Sides(unused self) -> i32 { return 4; }
}

class Rect {
  extend base: Shape;
  var w: i32;
  var h: i32;
  override fn Area(self) -> i32 { return self.w * self.h; }
}

fn AreaOf(s: Shape*) -> i32 { return s->Area(); }
fn SidesOf(s: Shape*) -> i32 { return s->Sides(); }

var r: Rect = {.base = {.id = 1}, .w = 6, .h = 7};

fn Run() -> i32 {
  Core.Print(AreaOf(&r));
  Core.Print(SidesOf(&r));
  return 0;
}
