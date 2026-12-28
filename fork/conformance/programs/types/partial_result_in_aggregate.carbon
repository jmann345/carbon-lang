// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   83
//   47
//   904
//   903
//   51
//   905
//   902
//   901
//
// A `partial` object that a function returns initializes an element of an
// array or a tuple, or a field of a class (docs/design/classes.md, "Partial
// facet"). Each object gets the vtable of the element's type, so a derived
// object in a `Square` element runs `Square`'s override, and the elements are
// destroyed in reverse order.

import Core library "io";

base class Shape {
  var sides: i32;
  fn Make(n: i32) -> partial Self { return {.sides = n}; }
  virtual fn Sides(self) -> i32 { return self.sides; }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(900 + self.sides); }
  }
}

base class Square {
  extend base: Shape;
  fn Make(n: i32) -> partial Self { return {.base = {.sides = n}}; }
  override fn Sides(self) -> i32 { return 40 + self.base.sides; }
}

class Holder {
  var s: Square;
  var k: i32;
}

fn Total(t: (Shape, Square)) -> i32 { return t.0.Sides() + t.1.Sides(); }

fn Run() -> i32 {
  var a: array(Square, 2) = (Square.Make(1), Square.Make(2));
  Core.Print(a[0].Sides() + a[1].Sides());
  Core.Print(Total((Shape.Make(3), Square.Make(4))));
  var h: Holder = {.s = Square.Make(5), .k = 6};
  Core.Print(h.s.Sides() + h.k);
  return 0;
}
