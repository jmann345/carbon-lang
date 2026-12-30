// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — if-let / let-else combined match+declaration
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   12
//   -50
//   3
//   -3
//   -2
//   -1
//
// The first binding copies ticket 2 into 3 before the next expression
// destroys its temporary. The then block can still read the binding.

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

class Key { var n: i32; }
impl Key as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }

choice Box { Pair(first: Ticket, key: i32), Missing }

fn Run() {
  var source: Ticket = {.id = 1};
  var box: Box = Box.Pair(source, 50);
  if (let .Pair(var x: Ticket, 0 + ({.n = 50} as Key).n) = box) {
    Core.Print(x.id);
  } else {
    Core.Print(90);
  }
}
