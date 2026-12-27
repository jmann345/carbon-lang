// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH returning two equal tuples loses the distinct addresses of their receivers
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   8
//   1
//
// Forward two identical tuples with distinct live receivers. Check both
// the address and the forwarded scalar.

import Core library "io";

class Item {
  var n: i32;
  musteval fn Address(ref self) -> Item* { return &self; }
}

eval fn Inner(p: Item*) -> (Item*, i32) { return (p, 1); }

musteval fn Outer(p: Item*) -> (Item*, i32) { return Inner(p); }

fn Show(a: (Item*, i32), b: (Item*, i32)) {
  Core.Print(if a.0 == b.0 then 1 else 0);
  Core.Print(a.0->n);
  Core.Print(b.1);
}

fn Run() {
  Show(Outer(({.n = 8} as Item).Address()),
       Outer(({.n = 8} as Item).Address()));
}
