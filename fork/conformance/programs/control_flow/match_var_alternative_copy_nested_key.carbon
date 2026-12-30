// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   61
//   15
//   61
//   30
//
// Constructing the box copies the nested pair from false to true.
// Only the inner tuple has a copy operation. Copying the Box calls it
// again before the nested key test, so both key tests fail.

import Core library "io";

class Local { var n: i32; }
alias Payload = (Local*, bool);

impl Payload as Core.Copy {
  fn Op(self) -> Self {
    Core.Print(61);
    return (self.0, not (self.1));
  }
}

choice Box { Pair(first: Payload, offset: i32), Missing }

fn Read(box: Box) -> i32 {
  match (box) {
    case var .Pair((x: Local*, true), a: i32) => { return x->n + a; }
    case .Pair((y: Local*, false), b: i32) => { return y->n + b + 1; }
    case .Missing => { return 0; }
  }
  return 30;
}

fn Run() {
  var local: Local = {.n = 7};
  var pair: Payload = (&local, false);
  var box: Box = Box.Pair(pair, 8);
  match (box) {
    case .Pair((p: Local*, true), n: i32) => { Core.Print(p->n + n); }
    default => { Core.Print(99); }
  }
  Core.Print(Read(box));
}
