// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: COMPILE-FAIL the checker aborts while determining whether a constant in this specialization is symbolic
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   5
//
// The second element of the pair has a different type in each instantiation.
// In both, the first element points to the temporary that Show reads.

import Core library "io";

class Item {
  var n: i32;
  musteval fn Address(ref self) -> Item* { return &self; }
}

musteval fn Pair[T: Core.Copy & Core.Destroy](p: Item*, v: T) -> (Item*, T) {
  return (p, v);
}

fn Show[T: Core.Copy & Core.Destroy](t: (Item*, T)) { Core.Print(t.0->n); }

fn Checked(generic T: Core.Copy & Core.Destroy, generic N: T) {
  Show(Pair(({.n = 5} as Item).Address(), N));
}

fn Run() {
  Checked(i32, 7);
  Checked(i64, 9);
}
