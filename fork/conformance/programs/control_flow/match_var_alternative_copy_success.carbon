// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   90
//   7
//   7
//   9
//   7
//   -9
//
// No tuple is formed by copying Box. A false key misses. On a true
// key, replacing the copied pointer changes only the local binding.
// The final -9 belongs to the standalone tuple declared last.

import Core library "io";

class Local { var n: i32; }
alias Payload = (Local*, bool);

impl Payload as Core.Copy {
  fn Op(self) -> Self {
    Core.Print(61);
    return (self.0, not (self.1));
  }
}

impl Payload as Core.DestroyImpl {
  fn Op(ref self) {
    let p: Local* = self.0;
    Core.Print(-(p->n));
  }
}

choice Box { Pair(first: Local*, key: bool), Missing }

fn Read(box: Box, other: Local*) -> i32 {
  match (box) {
    case var .Pair(x: Local*, true) => {
      Core.Print(x->n);
      x = other;
      return x->n;
    }
    default => { return 90; }
  }
}

fn Original(box: Box, expected: bool) -> i32 {
  match (box) {
    case .Pair(p: Local*, key: bool) if (key == expected) => { return p->n; }
    default => { return 99; }
  }
}

fn Run() {
  var local: Local = {.n = 7};
  var other: Local = {.n = 9};
  var box: Box = Box.Pair(&local, false);
  Core.Print(Read(box, &other));
  Core.Print(Original(box, false));
  var hit: Box = Box.Pair(&local, true);
  Core.Print(Read(hit, &other));
  Core.Print(Original(hit, true));
  var unused tuple: Payload = (&other, true);
}
