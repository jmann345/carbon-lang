// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   43
//   13
//   44
//   14
//   45
//   15
//   46
//   23
//
// A `partial Square` that a function returns, used to initialize a copyable
// `Shape` in a tuple element, a variable, a class field or an array element,
// is completed as a `Square` (docs/design/classes.md, "Partial facet"), so the
// virtual call in `Shape`'s copy runs `Square`'s override, and the copy is a
// `Shape`.

import Core library "io";

base class Shape {
  var sides: i32;
  fn Make(n: i32) -> partial Self { return {.sides = n}; }
  virtual fn Sides(self) -> i32 { return self.sides; }
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(self.Sides());
      return {.sides = self.sides + 10};
    }
  }
}

base class Square {
  extend base: Shape;
  fn Make(n: i32) -> partial Self { return {.base = {.sides = n}}; }
  override fn Sides(self) -> i32 { return 40 + self.base.sides; }
}

class Holder {
  var s: Shape;
}

fn Run() -> i32 {
  var t: (Shape, i32) = (Square.Make(3), 1);
  Core.Print(t.0.Sides());
  var s: Shape = Square.Make(4);
  Core.Print(s.Sides());
  var h: Holder = {.s = Square.Make(5)};
  Core.Print(h.s.Sides());
  var a: array(Shape, 2) = (Square.Make(6), Shape.Make(7));
  Core.Print(a[0].Sides() + a[1].Sides());
  return 0;
}
