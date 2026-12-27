// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: COMPILE-FAIL the checker aborts while determining whether a constant in this specialization is symbolic
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   9
//   0
//   7
//
// Equal values can mask a shared address. Compare the two pointers while both
// receivers are alive, and also observe a scalar from the second pair.

import Core library "io";

class Item {
  var n: i32;
  musteval fn Address(ref self) -> Item* { return &self; }
}

musteval fn Pair[T: Core.Copy & Core.Destroy](p: Item*, v: T) -> (Item*, T) {
  return (p, v);
}

fn Read[T: Core.Copy & Core.Destroy](a: (Item*, T), b: (Item*, T)) -> T {
  Core.Print(if a.0 == b.0 then 1 else 0);
  return b.1;
}

fn Checked(generic T: Core.Copy & Core.Destroy, generic A: T, generic B: T) -> T {
  return Read(Pair(({.n = 5} as Item).Address(), A),
              Pair(({.n = 5} as Item).Address(), B));
}

fn Run() {
  Core.Print(Checked(i64, 2, 9) as i32);
  Core.Print(Checked(i32, 4, 7));
}
