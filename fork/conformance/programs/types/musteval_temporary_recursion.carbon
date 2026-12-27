// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH nested live calls share the address of their equal temporary objects
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   1
//   0
//
// Two evaluations of the same expression in different live calls produce
// distinct objects. Within a single evaluation the two pointers in a
// compile-time result can denote either the same or different objects.

import Core library "io";

class Item {
  var n: i32;

  musteval fn Address(ref self) -> Item* { return &self; }

  musteval fn Pair(ref self, other: Item*, both: bool) -> (Item*, Item*) {
    if (both) { return (&self, &self); }
    return (&self, other);
  }
}

fn Same(p: (Item*, Item*)) -> i32 { return if p.0 == p.1 then 1 else 0; }

fn Compare(a: Item*, b: Item*, depth: i32) -> i32 {
  if (depth == 0) { return if a == b then 1 else 0; }
  return Compare(b, ({.n = 5} as Item).Address(), depth - 1);
}

fn Run() {
  var x: Item = {.n = 4};
  Core.Print(Compare(&x, &x, 2));
  Core.Print(Same(({.n = 5} as Item).Pair(
      ({.n = 5} as Item).Address(), true)));
  Core.Print(Same(({.n = 5} as Item).Pair(
      ({.n = 5} as Item).Address(), false)));
}
