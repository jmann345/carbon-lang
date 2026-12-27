// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH the inner call returns one address for separate objects in a specialization
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   5
//   5
//   0
//   7
//   7
//   0
//   5
//   5
//   0
//   7
//   7
//
// Both calls to Address depend on N. After instantiation, Identity must
// forward the address of each distinct live object with that initial value.

import Core library "io";

class Item {
  var n: i32;
  musteval fn Address(ref self) -> Item* { return &self; }
}

musteval fn Identity(p: Item*) -> Item* { return p; }

fn Check(p: Item*, q: Item*) {
  Core.Print(if p == q then 1 else 0);
  Core.Print(p->n);
  Core.Print(q->n);
}

fn Checked(generic N: i32) {
  Check(Identity(({.n = N} as Item).Address()),
        Identity(({.n = N} as Item).Address()));
}

fn Templated(template N: i32) {
  Check(Identity(({.n = N} as Item).Address()),
        Identity(({.n = N} as Item).Address()));
}

fn Run() {
  Checked(5);
  Checked(7);
  Templated(5);
  Templated(7);
}
