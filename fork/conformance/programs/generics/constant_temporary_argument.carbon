// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   7
//   5
//   7
//   5
//   9
//
// A compile-time argument that refers to a constant temporary: its address, and
// a class that holds its address. The function only reads the object.

import Core library "io";

class Item {
  var id: i32;
  eval fn Address(ref self) -> Item* { return &self; }
}

class Handle { var item: Item*; }

fn Generic(generic P: Item*) -> i32 { return P->id; }
fn Template(template P: Item*) -> i32 { return P->id; }
fn OfHandle(generic H: Handle) -> i32 { return H.item->id; }

class Holder(P: Item*) {
  fn AddTo[template T: type](x: T) -> i32 { return P->id + (x as i32); }
}

fn Run() -> i32 {
  Core.Print(Generic(({.id = 5} as Item).Address()));
  Core.Print(Generic(({.id = 7} as Item).Address()));
  Core.Print(Template(({.id = 5} as Item).Address()));
  Core.Print(Template(({.id = 7} as Item).Address()));
  Core.Print(OfHandle({.item = ({.id = 5} as Item).Address()}));
  Core.Print(Holder(({.id = 5} as Item).Address()).AddTo(4 as i32));
  return 0;
}
