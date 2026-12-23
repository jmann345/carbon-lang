// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";

import library "named";
import library "shape";

private class Item {
  fn Get(self) -> i32 { return self.value + 20; }
  var value: i32;
  static var made: i32 = 25;

  class Part {
    fn Get(unused self) -> i32 { return 21; }
  }
}

impl Item as Named {
  fn Name(unused self) -> i32 { return 22; }
}

private interface Hidden {
  fn Value() -> i32;
}

impl Shape as Hidden {
  fn Value() -> i32 { return 23; }
}

private class Derived {
  extend base: Shape;
  override fn Sides(unused self) -> i32 { return 24; }
}

alias ItemB = Item;

fn MadeB() -> i32 { return Item.made; }
fn MakeB() -> Item { return {.value = 0}; }
fn MakePartB() -> Item.Part { return {}; }
fn HiddenB() -> i32 { return Shape.(Hidden.Value)(); }
fn SidesB() -> i32 {
  var derived: Derived = {.base = {}};
  return CountSides(&derived);
}
