// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   7
//   61
//   7
//
// The two fields of Pair are separate objects. A copy of Box tests
// the original true key unchanged. Only copying the standalone tuple
// calls the tuple's copy operation and changes the key to false.

import Core library "io";

class Local { var n: i32; }
alias Payload = (Local*, bool);

impl Payload as Core.Copy {
  fn Op(self) -> Self {
    Core.Print(61);
    return (self.0, not (self.1));
  }
}

choice Box { Pair(first: Local*, key: bool), Missing }

fn Read(box: Box) -> i32 {
  match (box) {
    case var .Pair(x: Local*, true) => { return x->n; }
    case .Pair(y: Local*, false) => { return y->n + 1; }
    case .Missing => { return 0; }
  }
  return 30;
}

fn Original(box: Box) -> i32 {
  match (box) {
    case .Pair(p: Local*, true) => { return p->n; }
    default => { return 99; }
  }
}

fn Run() {
  var local: Local = {.n = 7};
  var box: Box = Box.Pair(&local, true);
  Core.Print(Read(box));
  Core.Print(Original(box));
  var pair: Payload = (&local, true);
  var standalone: Payload = pair;
  if (standalone.1) { Core.Print(99); } else { Core.Print(standalone.0->n); }
}
