// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   12
//   -3
//   2
//   -2
//   -1
//
// Copying the ticket changes its id alone. The two Boolean patterns
// still cover the value parameter, with no trailing return. The failed
// arm's ticket dies before Read returns the original id.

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

choice Box { Pair(first: Ticket, key: bool), Missing }

fn Read(box: Box) -> i32 {
  match (box) {
    case var .Pair(x: Ticket, true) => { return x.id; }
    case .Pair(y: Ticket, false) => { return y.id; }
    case .Missing => { return 0; }
  }
}

fn Run() {
  var source: Ticket = {.id = 1};
  var box: Box = Box.Pair(source, false);
  Core.Print(Read(box));
}
