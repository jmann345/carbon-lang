// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: function overloading (Carbon-native)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   1
//   12
//   dd
//   345
//   12
//   6
//   10
//   7
//
// Each field of a struct literal matches the part of the pattern with its name.
// A field with a call can be written in another place than its part, as long as
// no two calls change their order, which is an error by design
// (docs/design/pattern_matching.md, "Evaluation order"). Nothing is copied.

import Core library "io";

class Printed { var n: i32; }
impl Printed as Core.Copy {
  fn Op(self) -> Printed {
    Core.PrintChar('c');
    return {.n = self.n};
  }
}
impl Printed as Core.DestroyImpl {
  fn Op(unused ref self) { Core.PrintChar('d'); }
}
fn MakePrinted(n: i32) -> Printed {
  Core.Print(n);
  return {.n = n};
}

// Not copyable.
class Item { var n: i32; }
fn MakeItem(n: i32) -> Item { return {.n = n}; }

base class Base {
  virtual fn Set(self, {.item = var item: Item, .to = ref to: i32}) {
    to = item.n;
  }
}
class Derived {
  extend base: Base;
  override fn Set(self, {.item = var item: Item, .to = ref to: i32}) {
    item.n += 5;
    to = item.n;
  }
}

fn Generic[T: Core.Destroy]({.item = var unused item: T, .to = ref to: i32},
                            n: i32) {
  to += n;
}
fn Nested({.a = (var item: Item, n: i32), .b = {.to = ref to: i32}}) {
  to = item.n + n;
}

fn InOtherOrder() {
  let two: Printed = MakePrinted(2);
  let {.x = var x: Printed, .y = y: Printed} =
      {.y = two, .x = MakePrinted(1)};
  Core.Print(x.n * 10 + y.n);
}

fn Run() {
  InOtherOrder();
  Core.PrintChar('\n');

  let {.p = var p: Item, .q = (var q: Item, k: i64)} =
      {.p = MakeItem(3), .q = (MakeItem(4), 5)};
  Core.Print(p.n * 100 + q.n * 10 + (k as i32));

  // Not a literal.
  var whole: {.a: i32, .b: i32} = {.b = 2, .a = 1};
  let {.b = b: i32, .a = a: i32} = whole;
  Core.Print(a * 10 + b);

  var to: i32 = 0;
  let derived: Derived = {.base = {}};
  derived.Set({.to = ref to, .item = MakeItem(1)});
  Core.Print(to);
  Generic({.item = MakeItem(9), .to = ref to}, 4);
  Core.Print(to);
  Nested({.b = {.to = ref to}, .a = (MakeItem(5), 2)});
  Core.Print(to);
}
