// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -10
//   10
//   -20
//   20
//   1
//   30
//   40
//   1
//   93
//   91
//   -80
//   80
//   53
//   51
//   60
//   -70
//   70
//
// A generic of another library that has an object of type `partial T` runs the
// destructor of `T` in each specific (docs/design/values.md, "`Core.Destroy`"),
// also if `T` is final, as `Item`, or `const`.

import Core library "io";
import library "lib";

base class Square {
  extend base: Shape;
  override fn Get(self) -> i32 { return -self.base.id; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.base.id); } }
}
impl Square as Maker {
  fn Make(id: i32) -> partial Square { return {.base = Shape.Make(id)}; }
}

class Item {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(self.id); } }
}
impl Item as Maker {
  fn Make(id: i32) -> Item { return {.id = id}; }
}

base class Pair {
  var a: Item;
  var b: partial Shape;
}
impl Pair as Maker {
  fn Make(id: i32) -> partial Pair {
    return {.a = {.id = id + 1}, .b = Shape.Make(id + 3)};
  }
}

fn Run() -> i32 {
  var square: Square = {.base = Shape.Make(70)};
  var item: Item = {.id = 60};
  var pair: Pair = Pair.(Maker.Make)(50);
  Take(MakeBox(&square, 10));
  Discard(&square, 20);
  Take(MakeBox(&item, 30));
  Discard(&item, 40);
  var unused boxes: (Box(const Square), i32) =
      ({.value = Square.(Maker.Make)(80)}, 1);
  Take(MakeBox(&pair, 90));
  return 0;
}
