// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: OUTPUT-MISMATCH the expressions after the element that did not match are evaluated
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -50
//   4
//
// The evaluation of a pattern stops at the first element that does not match
// (docs/design/pattern_matching.md, "Evaluation order"), so the second
// expression makes no object.

import Core library "io";

class Owner { var n: i32; }
impl Owner as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }

choice Item { Pair(a: i32, b: i32), Other(n: i32) }

fn Run() {
  var item: Item = Item.Pair(5, 60);
  if (let .Pair(0 + ({.n = 50} as Owner).n, 0 + ({.n = 60} as Owner).n) = item) {
    Core.Print(3);
  } else {
    Core.Print(4);
  }
}
