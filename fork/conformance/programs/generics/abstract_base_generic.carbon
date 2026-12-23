// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Single inheritance
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   10
//   2
//   100
//   1
//   20
//   100
//   30
//   6
//   100
//   5
//   40
//   100
//
// A generic class extends a generic abstract class. A virtual call from a
// checked generic and from a template reaches the function of the specific, and
// each specific destroys its own fields: those of type `Item` print their
// number, those of type `i32` print nothing. The destructor of the abstract
// class prints 100, and it runs after the fields of the derived class are
// destroyed.

import Core library "io";

class Item {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(self.id); } }
}

abstract class Base(T: Core.Destroy) {
  var first: T;
  abstract fn Get(self) -> i32;
  impl as Core.DestroyImpl { fn Op(ref unused self) { Core.Print(100); } }
}

class Derived(T: Core.Destroy) {
  extend base: Base(T);
  var second: T;
  var result: i32;
  override fn Get(self) -> i32 { return self.result; }
}

fn Checked[T: Core.Destroy](object: Derived(T)*) -> i32 {
  let abstract_base: Base(T)* = object;
  return abstract_base->Get();
}

fn Template[template T: Core.Destroy](var object: Derived(T)) {
  let abstract_base: Base(T)* = &object;
  Core.Print(abstract_base->Get());
}

fn Run() -> i32 {
  if (true) {
    var a: Derived(Item) = {.base = {.first = {.id = 1}},
                            .second = {.id = 2}, .result = 10};
    Core.Print(Checked(&a));
  }
  if (true) {
    var b: Derived(i32) = {.base = {.first = 3}, .second = 4, .result = 20};
    Core.Print(Checked(&b));
  }
  Template({.base = {.first = {.id = 5}},
            .second = {.id = 6}, .result = 30} as Derived(Item));
  Template({.base = {.first = 7}, .second = 8, .result = 40} as Derived(i32));
  return 0;
}
