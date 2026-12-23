// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

import library "named";
import library "shape";

private class Item {
  fn Get(self) -> i32 { return self.value + 10; }
  var value: i32;
  static var made: i32 = 15;

  class Part {
    fn Get(unused self) -> i32 { return 11; }
  }
}

impl Item as Named {
  fn Name(unused self) -> i32 { return 12; }
}

private interface Hidden {
  fn Value() -> i32;
}

impl Shape as Hidden {
  fn Value() -> i32 { return 13; }
}

private class Derived {
  extend base: Shape;
  override fn Sides(unused self) -> i32 { return 14; }
}

alias ItemA = Item;

fn MadeA() -> i32 { return Item.made; }
fn MakeA() -> Item { return {.value = 0}; }
fn MakePartA() -> Item.Part { return {}; }
fn HiddenA() -> i32 { return Shape.(Hidden.Value)(); }
fn SidesA() -> i32 {
  var derived: Derived = {.base = {}};
  return CountSides(&derived);
}
