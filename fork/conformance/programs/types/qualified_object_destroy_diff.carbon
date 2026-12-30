// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
//
// An object of type `const T` or `partial T` is destroyed as a `T` is: its own
// destructor runs, then those of its subobjects in the reverse order of their
// initialization (docs/design/values.md, "`Core.Destroy`" and
// "`Core.SubobjectDestroy`"). Each destructor prints the number of its object.
// Differential pair: qualified_object_destroy_diff.diff.cpp computes the
// expected lines with the same objects in C++17 (no EXPECT-STDOUT).

import Core library "io";

class Item {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(self.id); } }
}

base class Bottom {
  var id: i32;
  var item: Item;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(self.id); } }
}

// Has no destructor of its own.
base class Middle {
  extend base: Bottom;
  var item: Item;
}

base class Top {
  extend base: Middle;
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(self.id); } }
}

abstract class Shape {
  var id: i32;
  var item: Item;
  virtual fn Area(self) -> i32 { return self.id; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(self.id); } }
}

class Plain { var n: i32; }

fn MakeBottom(id: i32) -> partial Bottom {
  return {.id = id, .item = {.id = id + 1}};
}
fn MakeMiddle(id: i32) -> partial Middle {
  return {.base = MakeBottom(id), .item = {.id = id + 2}};
}
fn MakeTop(id: i32) -> partial Top {
  return {.base = MakeMiddle(id), .id = id + 3};
}
fn MakeShape(id: i32) -> partial Shape {
  return {.id = id, .item = {.id = id + 1}};
}

fn Variables() {
  var unused a: partial Bottom = MakeBottom(10);
  var unused b: partial Top = MakeTop(20);
  var unused c: const Top = MakeTop(30);
  var unused d: const (partial Top) = MakeTop(40);
  var unused e: partial Shape = MakeShape(50);
  var unused f: array(partial Bottom, 2) = (MakeBottom(60), MakeBottom(70));
  Core.Print(1);
}

fn MakeItem(id: i32) -> Item { return {.id = id}; }
fn MakePair(id: i32) -> (Item, Item) {
  return ({.id = id}, {.id = id + 1});
}
fn MakeStruct(id: i32) -> {.x: Item, .y: Item} {
  return {.x = {.id = id}, .y = {.id = id + 1}};
}

class Fields {
  var a: partial Bottom;
  var b: const (Item, Item);
  var c: const {.x: Item, .y: Item};
  var d: (const Item, partial Middle);
}

fn Aggregates() {
  var unused fields: const Fields = {
    .a = MakeBottom(100),
    .b = MakePair(110),
    .c = MakeStruct(120),
    .d = (MakeItem(130), MakeMiddle(140))};
  Core.Print(2);
}

// The specific decides what is destroyed.
class Box(T: Core.Destroy) { var value: partial T; }
class TemplateBox(template T: type) { var value: partial T; }

fn Hold[T: Core.Destroy](var unused x: partial T) { Core.Print(3); }

fn Generics() {
  var unused a: Box(Top) = {.value = MakeTop(200)};
  var unused b: Box(Bottom) = {.value = MakeBottom(210)};
  var unused c: TemplateBox(Top) = {.value = MakeTop(220)};
  var unused d: TemplateBox(Shape) = {.value = MakeShape(230)};
  var unused e: TemplateBox(const Shape) = {.value = MakeShape(235)};
  Hold(MakeTop(240));
  Hold(MakeBottom(250));
}

fn Run() -> i32 {
  Variables();
  Aggregates();
  Generics();
  return 0;
}
