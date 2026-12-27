// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//
// Outer forwards the tuple returned by Inner into the argument of Show.

import Core library "io";

class Item {
  var n: i32;
  musteval fn Address(ref self) -> Item* { return &self; }
}

eval fn Inner(p: Item*) -> (Item*, i32) { return (p, 1); }

musteval fn Outer(p: Item*) -> (Item*, i32) { return Inner(p); }

fn Show(t: (Item*, i32)) { Core.Print(t.0->n); }

fn Run() { Show(Outer(({.n = 8} as Item).Address())); }
