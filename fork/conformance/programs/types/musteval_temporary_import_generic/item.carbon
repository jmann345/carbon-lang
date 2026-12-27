// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "item";

class Item {
  var n: i32;
  musteval fn Address(ref self) -> Item* { return &self; }
}

fn Same(p: Item*, q: Item*) -> i32 {
  return if p == q then 1 else 0;
}

fn Check(generic N: i32) -> i32 {
  return Same(({.n = N} as Item).Address(), ({.n = N} as Item).Address());
}
