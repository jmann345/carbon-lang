// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Single inheritance
// EXPECT-EXIT: 0
//
// Objects of classes that extend an abstract class are made, returned, copied,
// assigned, passed and destroyed. The destructors run from the derived class to
// the base, each followed by those of the fields in reverse order, and the
// destructor of an abstract class runs like any other (docs/design/values.md,
// "`Core.SubobjectDestroy`"). Each destructor prints the number of its object.
// Differential pair: abstract_base_destroy_diff.diff.cpp computes the expected
// lines with the same classes in C++17 (no EXPECT-STDOUT).

import Core library "io";

class Item {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(self.id); } }
  impl as Core.Copy { fn Op(self) -> Self { return {.id = self.id + 500}; } }
}

abstract class Level1 {
  var id: i32;
  var item: Item;
  protected fn Make(id: i32) -> partial Self {
    return {.id = id, .item = {.id = id + 1}};
  }
  abstract fn Sum(self) -> i32;
  fn Twice(self) -> i32 { return 2 * self.Sum(); }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(self.id); } }
}

// Has no destructor of its own and leaves `Sum` abstract.
abstract class Level2 {
  extend base: Level1;
  var item: Item;
  virtual fn Name(self) -> i32 { return 2; }
}

base class Level3 {
  extend base: Level2;
  override fn Sum(self) -> i32 { return self.base.base.id + self.base.item.id; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(self.Sum()); } }
}

class Level4 {
  extend base: Level3;
  var item: Item;
  override fn Name(self) -> i32 { return 4; }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(self.Name() * 1000); }
  }
  impl as Core.Copy {
    fn Op(self) -> Self {
      return {.base = {.base = {.base = {.id = self.id + 500,
                                         .item = self.base.base.base.item},
                                .item = self.base.base.item}},
              .item = self.item};
    }
  }
}

fn Make3(id: i32) -> Level3 {
  return {.base = {.base = {.id = id, .item = {.id = id + 1}},
                   .item = {.id = id + 2}}};
}
fn Make4(id: i32) -> Level4 {
  returned var result: Level4 = {.base = Make3(id), .item = {.id = id + 3}};
  return var;
}

fn SumOf(object: Level1*) -> i32 { return object->Twice(); }
fn NameOf(object: Level2*) -> i32 { return object->Name(); }

fn ByValue(object: Level1) -> i32 { return object.Sum(); }
fn ByVar(var object: Level4) { Core.Print(object.Sum()); }
fn Generic[T: Core.Destroy](var unused object: T) { Core.Print(-1); }

class Fields {
  var a: Level3;
  var b: const Level4;
}

fn Objects() {
  var a: Level3 = Make3(10);
  var b: Level4 = Make4(20);
  Core.Print(SumOf(&a) + NameOf(&a));
  Core.Print(SumOf(&b) + NameOf(&b));
  var unused c: const Level4 = Make4(30);
  var unused d: (Level3, Level4) = (Make3(40), Make4(50));
  var e: array(Level4, 2) = (Make4(60), Make4(70));
  Core.Print(SumOf(&e[1]));
  var unused f: Fields = {.a = Make3(80), .b = Make4(90)};
  Core.Print(-2);
}

fn Copies() {
  var a: Level4 = Make4(100);
  var b: Level4 = a;
  Core.Print(SumOf(&b) + NameOf(&b));
  Core.Print(-3);
}

fn Calls() {
  Make4(200);
  Core.Print(ByValue(Make3(210)));
  ByVar(Make4(220));
  Generic(Make3(230));
  Generic(Make4(240));
}

fn Run() -> i32 {
  Objects();
  Copies();
  Calls();
  return 0;
}
