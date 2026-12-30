// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   54
//   6
//   7
//   5476
//   5476321
//
// Both reached copies die in reverse order on the nested mismatch.
// Breaking out of the next arm destroys the second pair of copies,
// leaving the enclosing tuple and source alive until Read returns.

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

fn Read() -> i32 {
  var source: Ticket = {.id = 1};
  var pair: (Cell, (Cell, i32)) = (Cell.Full(source), (Cell.Full(source), 1));
  while (true) {
    match (pair) {
      case (var a: Cell, (var b: Cell, 0)) => {
        return Number(a) + Number(b);
      }
      case (var x: Cell, (var y: Cell, 1)) => {
        Core.Print(dropped);
        Core.Print(Number(x));
        Core.Print(Number(y));
        break;
      }
      default => { return 0; }
    }
  }
  return dropped;
}

fn Run() {
  Core.Print(Read());
  Core.Print(dropped);
}
