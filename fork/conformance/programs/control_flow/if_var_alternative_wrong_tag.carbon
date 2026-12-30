// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — if-let / let-else combined match+declaration
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   12
//   -3
//   90
//   -2
//   -1
//
// The outer var copies the active Other into its own Box. Its tag
// fails the Pair test, so ticket 3 dies before the else block. There
// is no Pair to read and no tuple copy. Tickets 2 and 1 outlive it.

import Core library "io";

class Local { var n: i32; }
alias Payload = (Local*, bool);

impl Payload as Core.Copy {
  fn Op(self) -> Self {
    Core.Print(61);
    return (self.0, not (self.1));
  }
}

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

choice Box { Pair(first: Local*, key: bool), Other(value: Ticket) }

fn Run() {
  var source: Ticket = {.id = 1};
  var box: Box = Box.Other(source);
  if (var .Pair(x: Local*, true) = box) {
    Core.Print(x->n);
  } else {
    Core.Print(90);
  }
}
