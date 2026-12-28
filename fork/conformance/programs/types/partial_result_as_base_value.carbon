// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   903
//   44
//   904
//   1
//   44
//   2
//   904
//
// A `partial` object that a function returns becomes a value of its class or of
// a base class (docs/design/classes.md, "Partial facet"). The object keeps the
// vtable of its own class, so a virtual call through a base-class value runs
// the derived override, and the temporary is destroyed at the end of the
// full-expression, or at the end of the scope when a `let` binds it.

import Core library "io";

base class Shape {
  var sides: i32;
  fn Make() -> partial Self { return {.sides = 3}; }
  virtual fn Sides(self) -> i32 { return self.sides; }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(900 + self.sides); }
  }
}

base class Square {
  extend base: Shape;
  fn Make() -> partial Self { return {.base = {.sides = 4}}; }
  override fn Sides(self) -> i32 { return 40 + self.base.sides; }
}

fn CountSides(shape: Shape) -> i32 { return shape.Sides(); }

fn Run() -> i32 {
  Core.Print(CountSides(Shape.Make()));
  Core.Print(CountSides(Square.Make()));
  Core.Print(1);
  let b: Shape = Square.Make();
  Core.Print(b.Sides());
  Core.Print(2);
  return 0;
}
