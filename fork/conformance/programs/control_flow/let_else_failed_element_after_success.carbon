// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — if-let / let-else combined match+declaration
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   3
//   4321
//
// The first declaration keeps copy 3 alive. The second makes copy 4
// before failing. Only 4 has died when the else block reads first.

import Core library "io";

var issued: i32 = 1;
var dropped: i32 = 0;

class Ticket {
  var id: i32;
  impl as Core.Copy {
    fn Op(unused self) -> Self {
      ++issued;
      return {.id = issued};
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { dropped = 10 * dropped + self.id; }
  }
}

choice Slot(T: Core.Copy & Core.Destroy) { Full(value: T), Empty }
alias Cell = Slot(Ticket);

fn Number(cell: Cell) -> i32 {
  match (cell) {
    case .Full(t: Ticket) => { return t.id; }
    case .Empty => { return 0; }
  }
}

fn RunMatch() -> i32 {
  var source: Ticket = {.id = 1};
  var pair: (Cell, i32) = (Cell.Full(source), 1);
  let (var first: Cell, 1) = pair else { return 0; }
  let (var second: Cell, 0) = pair else {
    Core.Print(dropped);
    return Number(first);
  }
  return Number(second);
}

fn Run() {
  Core.Print(RunMatch());
  Core.Print(dropped);
}
