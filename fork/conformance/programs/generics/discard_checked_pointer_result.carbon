// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   -7
//   10
//   20
//   -7
//   20
//   30
//   -7
//   -90
//
// The pointer and the object it points to have distinct destructors.
// Discarding a reference to either object leaves it alive. Only the
// fresh pointer results have work before 30, including in Drop.

import Core library "io";

class Item {
  var n: i32;
  impl as Core.DestroyImpl {
    fn Op(ref unused self) { Core.Print(-90); }
  }
}
impl Item* as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(-(self->n)); }
}

fn Borrow(ref p: Item*) -> ref Item* { return p; }
fn Relay[T: type](p: T*) -> T* { return p; }
fn Drop[T: type](p: T*) {
  Relay(p);
  Core.Print(20);
}

fn Run() {
  var item: Item = {.n = 7};
  var p: Item* = &item;
  Borrow(ref p);
  let view: const Item* = p;
  *view;
  Core.Print(view->n);
  Relay(p);
  Core.Print(10);
  var flag: bool = true;
  Drop(&flag);
  Drop(p);
  Core.Print(30);
}
