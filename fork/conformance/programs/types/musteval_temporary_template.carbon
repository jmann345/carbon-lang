// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH instantiation gives distinct receivers with equal values the same address
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   0
//   0
//   0
//
// The arguments are symbolic in the generic body. Each instantiation
// creates two distinct objects with the same initial value.

import Core library "io";

class Item {
  var n: i32;
  musteval fn Address(ref self) -> Item* { return &self; }
}

fn Same(p: Item*, q: Item*) -> i32 {
  return if p == q then 1 else 0;
}

fn Test(template N: i32) {
  Core.Print(Same(({.n = N} as Item).Address(), ({.n = N} as Item).Address()));
}

fn Checked(generic N: i32) {
  Core.Print(Same(({.n = N} as Item).Address(), ({.n = N} as Item).Address()));
}

fn Run() {
  Test(5);
  Test(7);
  Checked(5);
  Checked(7);
}
