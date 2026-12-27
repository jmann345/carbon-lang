// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a `musteval` method of a generic class returns the address of its receiver
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   0
//
// Both temporaries in each call to Same are alive at once. Even with equal
// initializers, they have distinct addresses.

import Core library "io";

class Item(T: type) {
  var n: T;
  musteval fn Address(ref self) -> Item(T)* { return &self; }
}

fn Same(p: Item(i32)*, q: Item(i32)*) -> i32 {
  return if p == q then 1 else 0;
}

fn Run() {
  Core.Print(Same(({.n = 5} as Item(i32)).Address(),
                  ({.n = 5} as Item(i32)).Address()));
  Core.Print(Same(({.n = 7} as Item(i32)).Address(),
                  ({.n = 7} as Item(i32)).Address()));
}
