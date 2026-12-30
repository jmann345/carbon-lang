// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — if-let / let-else combined match+declaration
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   4
//
// The two cells hold tickets 2 and 3. Only the first binding makes a
// copy, ticket 4. Failure at the middle element must skip the last one.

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

fn Run() {
  var source: Ticket = {.id = 1};
  var triple: (Cell, i32, Cell) = (Cell.Full(source), 1, Cell.Full(source));
  if (let (var first: Cell, 0, var last: Cell) = triple) {
    Core.Print(Number(first) + Number(last));
  } else {
    Core.Print(issued);
    Core.Print(dropped);
  }
}
