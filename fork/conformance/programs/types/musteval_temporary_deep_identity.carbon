// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH forwarding two addresses through recursive calls merges two live temporaries
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//
// Both objects are live during Same. Forwarding their addresses through
// recursive calls must preserve their distinct identities.

import Core library "io";

class Item {
  var n: i32;
  musteval fn Address(ref self) -> Item* { return &self; }
}

eval fn R(p: Item*, n: i32) -> Item* {
  if (n == 0) { return p; }
  return R(p, n - 1);
}

musteval fn F(p: Item*, n: i32) -> Item* { return R(p, n); }

fn Same(p: Item*, q: Item*) -> i32 { return if p == q then 1 else 0; }

fn Run() {
  Core.Print(Same(F(({.n = 8} as Item).Address(), 300),
                  F(({.n = 8} as Item).Address(), 300)));
}
