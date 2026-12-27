// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH distinct receivers return the same pointer alongside different integer values
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   7
//   9
//
// The return value combines an address supplied by the caller with an
// integer computed in the callee.

import Core library "io";

class Item {
  var n: i32;

  musteval fn Pair(ref self, value: i32) -> (Item*, i32) {
    return (&self, value + 1);
  }
}

fn Check(p: (Item*, i32), q: (Item*, i32)) {
  Core.Print(if p.0 == q.0 then 1 else 0);
  Core.Print(p.1);
  Core.Print(q.1);
}

fn Run() {
  Check(({.n = 5} as Item).Pair(6), ({.n = 5} as Item).Pair(8));
}
