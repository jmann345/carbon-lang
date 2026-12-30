// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// KNOWN-FAIL: OUTPUT-MISMATCH a later field mismatch skips the earlier var binding's copy and destruction
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   4
//   3421
//
// The source is 1 and pair.a owns 2. The first arm copies 2 into first
// before the test of .b fails. Copy 3 must die before the next arm gets
// its own copy 4 (docs/design/pattern_matching.md).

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
  var pair: {.a: Cell, .b: i32} = {.a = Cell.Full(source), .b = 1};
  match (pair) {
    case {.a = var first: Cell, .b = 0} => { return Number(first); }
    case {.a = var second: Cell, .b = 1} => {
      Core.Print(dropped);
      return Number(second);
    }
    default => { return 0; }
  }
}

fn Run() {
  Core.Print(RunMatch());
  Core.Print(dropped);
}
