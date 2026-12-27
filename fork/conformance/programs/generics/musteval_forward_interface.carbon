// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: OUTPUT-MISMATCH the two interface implementations share the address of a temporary in their returned tuples
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   8
//   1
//   2
//
// Two checked interface implementations return different tags. Outer
// forwards the tuple from the implementation selected by T.

import Core library "io";

class Item {
  var n: i32;
  musteval fn Address(ref self) -> Item* { return &self; }
}

interface Builder {
  eval fn Inner(p: Item*) -> (Item*, i32);
}

class First {}
class Second {}

impl First as Builder {
  eval fn Inner(p: Item*) -> (Item*, i32) { return (p, 1); }
}

impl Second as Builder {
  eval fn Inner(p: Item*) -> (Item*, i32) { return (p, 2); }
}

musteval fn Outer(generic T: Builder, p: Item*) -> (Item*, i32) {
  return T.Inner(p);
}

fn Show(a: (Item*, i32), b: (Item*, i32)) {
  Core.Print(if a.0 == b.0 then 1 else 0);
  Core.Print(a.0->n);
  Core.Print(a.1);
  Core.Print(b.1);
}

fn Run() {
  Show(Outer(First, ({.n = 8} as Item).Address()),
       Outer(Second, ({.n = 8} as Item).Address()));
}
