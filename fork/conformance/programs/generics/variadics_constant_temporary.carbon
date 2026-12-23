// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   15
//   15
//   -15
//   -15
//
// Two arguments of a variadic function are the addresses of two objects, also if
// both objects are made from the same constant.

import Core library "io";

class Item {
  var id: i32;
  eval fn Address(ref self) -> Item* { return &self; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

interface Bump { fn Op(self); }
impl Item* as Bump {
  fn Op(self) {
    self->id += 10;
    Core.Print(self->id);
  }
}

fn BumpEach[... each T: Bump](... each x: each T) { ... each x.(Bump.Op)(); }

fn Run() -> i32 {
  BumpEach(({.id = 5} as Item).Address(), ({.id = 5} as Item).Address());
  return 0;
}
