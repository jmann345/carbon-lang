// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//
// The tuple initializes a variable. Only read the integer after the
// initializer ends because the temporary Item then expires.

import Core library "io";

class Item {
  var n: i32;
  musteval fn Address(ref self) -> Item* { return &self; }
}

eval fn Inner(p: Item*) -> (Item*, i32) { return (p, 1); }

musteval fn Outer(p: Item*) -> (Item*, i32) { return Inner(p); }

fn Run() {
  var result: (Item*, i32) = Outer(({.n = 8} as Item).Address());
  Core.Print(result.1);
}
