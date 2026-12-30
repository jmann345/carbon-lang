// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — if-let / let-else combined match+declaration
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   12
//   13
//   80
//   -4
//   -3
//   12
//   13
//   -4
//   -3
//   90
//   -2
//   -1
//
// Each test creates a box with Ticket 3 and copies it into 4. Destroy
// the binding before its box, even on the final failed comparison.

import Core library "io";

class Ticket {
  var id: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(10 + self.id);
      return {.id = self.id + 1};
    }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

choice Cell { Full(value: Ticket), Empty }
choice Box { Pair(first: Cell, key: i32), Missing }

fn Hit(unused value: Cell) { Core.Print(80); }

fn Run() {
  var source: Ticket = {.id = 1};
  var cell: Cell = Cell.Full(source);
  var key: i32 = 0;
  while (let .Pair(var x: Cell, 0) = Box.Pair(cell, key)) {
    Hit(x);
    key = 1;
  }
  Core.Print(90);
}
