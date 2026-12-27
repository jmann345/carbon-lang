// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH the chosen pointer compares equal to the other live object
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   0
//   0
//   1
//
// A selected pointer must name one of two equal but distinct live objects.
// Inspect both addresses before the statement ends, independent of cleanup order.

import Core library "io";

class Item {
  var n: i32;
  musteval fn Address(ref self) -> Item* { return &self; }
  musteval fn Select(ref self, other: Item*, first: bool)
      -> (Item*, Item*, Item*) {
    let selected: Item* = if first then &self else other;
    return (&self, other, selected);
  }
}

fn Check(p: (Item*, Item*, Item*)) {
  Core.Print(if p.2 == p.0 then 1 else 0);
  Core.Print(if p.2 == p.1 then 1 else 0);
}

fn Run() {
  Check(({.n = 5} as Item).Select(({.n = 5} as Item).Address(), true));
  Check(({.n = 5} as Item).Select(({.n = 5} as Item).Address(), false));
}
