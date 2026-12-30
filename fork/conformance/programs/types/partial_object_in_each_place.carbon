// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   -102
//   -2
//   -101
//   -1
//   3
//   4
//   -104
//   -4
//   -103
//   -3
//   5
//   6
//   7
//   -107
//   -7
//   -106
//   -6
//   -105
//   -5
//   8
//   9
//   -108
//   -8
//   -109
//   -9
//   10
//   -110
//   -10
//
// An object of type `partial Square` runs the destructor of `Square` and then
// that of its base, which is `abstract`, as an object of type `Square` does
// (docs/design/values.md, "`Core.Destroy`" and "`Core.SubobjectDestroy`").

import Core library "io";

abstract class Shape {
  var id: i32;
  protected fn Make(id: i32) -> partial Self {
    Core.Print(id);
    return {.id = id};
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

base class Square {
  extend base: Shape;
  var side: i32;
  fn Make(id: i32) -> partial Self {
    return {.base = Shape.Make(id), .side = id + 100};
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.side); } }
}

class Holder {
  var first: partial Square;
  var second: const (partial Square);
}
class Box(T: type) { var value: T; }

fn Take[T: Core.Destroy](var unused x: T) {}

fn Arguments() { Take((Square.Make(1), Square.Make(2))); }
fn Fields() {
  var unused holder: Holder = {.first = Square.Make(3),
                               .second = Square.Make(4)};
}
fn Elements() {
  var unused boxes: (Box(partial Square), array(partial Square, 2)) =
      ({.value = Square.Make(5)}, (Square.Make(6), Square.Make(7)));
}
fn Assign() {
  var square: partial Square = Square.Make(8);
  square = Square.Make(9);
}

fn Run() {
  Arguments();
  Fields();
  Elements();
  Assign();
  Square.Make(10);
}
