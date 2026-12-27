// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH a forwarded pointer aliases the pointer into a separate live temporary
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   0
//
// Follow a pointer through a compile-time call and an inner eval call.
// Both calls pass through the address of the original object.

import Core library "io";

class Item {
  var n: i32;
  eval fn Address(ref self) -> Item* { return &self; }
}

eval fn Forward(p: Item*) -> Item* { return p; }

musteval fn Identity(p: Item*) -> Item* { return Forward(p); }

fn Same(p: Item*, q: Item*) -> i32 {
  return if p == q then 1 else 0;
}

fn Run() {
  Core.Print(Same(({.n = 5} as Item).Address(), ({.n = 5} as Item).Address()));
  Core.Print(Same(Identity(({.n = 5} as Item).Address()),
                  Identity(({.n = 5} as Item).Address())));
}
