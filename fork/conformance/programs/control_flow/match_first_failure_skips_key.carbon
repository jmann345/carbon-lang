// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   90
//
// A pure expression pattern also short-circuits. The first mismatch
// skips the later field, so there is no Key to destroy.

import Core library "io";

class Key { var n: i32; }
impl Key as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }

fn Run() {
  var pair: (i32, i32) = (1, 50);
  match (pair) {
    case (0, 0 + ({.n = 50} as Key).n) => { Core.Print(80); }
    default => { Core.Print(90); }
  }
}
