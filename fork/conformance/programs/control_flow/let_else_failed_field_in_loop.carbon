// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — if-let / let-else combined match+declaration
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   34
//   2
//   3421
//
// The first field named by the pattern is the second field of the pair.
// Its copy dies before the else block, exactly once per iteration. The
// continue and break leave the enclosing pair alive.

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
  var pair: {.a: i32, .b: Cell} = {.a = 1, .b = Cell.Full(source)};
  var turn: i32 = 0;
  while (true) {
    let {.b = var x: Cell, .a = 0} = pair else {
      Core.Print(dropped);
      ++turn;
      if (turn == 1) { continue; }
      break;
    }
    return Number(x);
  }
  return Number(pair.b);
}

fn Run() {
  Core.Print(RunMatch());
  Core.Print(dropped);
}
