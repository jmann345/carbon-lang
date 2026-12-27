// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   11
//   12
//
// The pointer comes from the caller. The sibling tuple is initialized by
// a nested call whose arguments contain no temporary references.

import Core library "io";

class Item {
  var n: i32;
  musteval fn Address(ref self) -> Item* { return &self; }
}

eval fn Tags(n: i32) -> (i32, i32) { return (n, n + 1); }

musteval fn Label(p: Item*, n: i32) -> (Item*, (i32, i32)) {
  return (p, Tags(n));
}

fn Show(t: (Item*, (i32, i32))) {
  Core.Print(t.0->n);
  Core.Print(t.1.0);
  Core.Print(t.1.1);
}

fn Run() { Show(Label(({.n = 8} as Item).Address(), 11)); }
