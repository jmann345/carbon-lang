// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — if-let / let-else combined match+declaration
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   12
//   13
//   -4
//   90
//   -3
//   -2
//   -1
//
// The key fails after the first binding copies Ticket 3. The copy must
// die before the else block. The named box remains alive in that block.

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
  var box: Box = Box.Pair(cell, 1);
  if (let .Pair(var x: Cell, 0) = box) {
    Hit(x);
  } else {
    Core.Print(90);
  }
}
