// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8

import Core library "io";

class Item {
  var n: i32;
  musteval fn Address(ref self) -> Item* { return &self; }
}

eval fn Id(p: Item*) -> Item* { return p; }

eval fn R(p: Item*, n: i32) -> Item* {
  if (n == 0) { return p; }
  return R(Id(Id(Id(Id(p)))), n - 1);
}

musteval fn F(p: Item*, n: i32) -> Item* { return R(p, n); }

fn Run() { Core.Print(F(({.n = 8} as Item).Address(), 250)->n); }
