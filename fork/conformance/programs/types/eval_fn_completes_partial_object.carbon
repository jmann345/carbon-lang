// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   704
//   705
//   706
//   707
//   708
//   809
//   709
//   10
//   2
//
// An `eval fn` turns an object of the partial class type into a complete one,
// which fills in its vtable pointer (docs/design/classes.md, "Partial class
// type"). The result is a constant that behaves as the object that an ordinary
// function makes, for a class that inherits its vtable pointer too: a virtual
// call through a value or a pointer of the base class runs the override, which
// uses a field of the derived class.

import Core library "io";

base class Shape {
  var n: i32;
  virtual fn Get(self) -> i32 { return self.n; }
  eval fn Make(n: i32) -> partial Self { return {.n = n}; }
}

base class Square {
  extend base: Shape;
  var m: i32;
  override fn Get(self) -> i32 { return self.n + 100 * self.m; }
  eval fn Make(n: i32) -> partial Self {
    return {.base = Shape.Make(n), .m = 7};
  }
}

base class Scaled(N: i32) {
  extend base: Shape;
  override fn Get(self) -> i32 { return self.n + 100 * N; }
}

eval fn MakeShape(n: i32) -> Shape { return Shape.Make(n); }
eval fn MakeSquare(n: i32) -> Square { return Square.Make(n); }
musteval fn MustMakeSquare(n: i32) -> Square { return Square.Make(n); }
eval fn MakeScaled(generic N: i32, n: i32) -> Scaled(N) {
  return {.base = Shape.Make(n)};
}

let global: Square = MakeSquare(5);

fn Get(shape: Shape) -> i32 { return shape.Get(); }

// `X` is a constant object, and its base class part belongs to that object.
fn GetConstant(generic X: Square) -> i32 { return Get(X); }

fn Run() -> i32 {
  let shape: Shape = MakeShape(3);
  Core.Print(shape.Get());

  var square: Square = MakeSquare(4);
  let p: Shape* = &square;
  Core.Print(p->Get());
  Core.Print(global.Get());
  Core.Print(Get(MakeSquare(6)));
  let shape7: Shape = MustMakeSquare(7);
  Core.Print(shape7.Get());
  Core.Print(GetConstant(MakeSquare(8)));
  Core.Print(Get(MakeScaled(8, 9)));

  // The argument is not a constant.
  var n: i32 = 9;
  Core.Print(Get(MakeSquare(n)));

  var a: array(i32, MakeSquare(2).n) = (1, 10);
  Core.Print(a[1]);
  var b: array(i32, MakeShape(1).n) = (2,);
  Core.Print(b[0]);
  return 0;
}
