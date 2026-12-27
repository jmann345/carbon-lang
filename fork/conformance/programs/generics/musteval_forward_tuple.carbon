// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: OUTPUT-MISMATCH specializations of the outer function return the same address for distinct receivers
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   8
//   9
//
// Two specifics of Outer call the same Inner. Their live results must
// retain different receiver addresses and their own payloads.

import Core library "io";

class Item {
  var n: i32;
  musteval fn Address(ref self) -> Item* { return &self; }
}

eval fn Inner(p: Item*, n: i32) -> (Item*, i32) { return (p, n); }

musteval fn Outer[T: type](unused tag: T, p: Item*, n: i32) -> (Item*, i32) {
  return Inner(p, n);
}

fn Show(a: (Item*, i32), b: (Item*, i32)) {
  Core.Print(if a.0 == b.0 then 1 else 0);
  Core.Print(a.1);
  Core.Print(b.1);
}

fn Run() {
  Show(Outer(true, ({.n = 8} as Item).Address(), 8),
       Outer(2 as i32, ({.n = 8} as Item).Address(), 9));
}
