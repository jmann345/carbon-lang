// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — if-let / let-else combined match+declaration
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   13
//   14
//   -4
//   8
//   3
//   -3
//   90
//   -2
//   -1
//
// The loop condition owns ticket 3. The inner declaration's ticket 4
// dies on the nested key mismatch, before the else block reads ticket 3.
// Breaking destroys ticket 3 and leaves the source and box alive.

import Core library "io";

var issued: i32 = 1;

class Ticket {
  var id: i32;
  impl as Core.Copy {
    fn Op(unused self) -> Self {
      ++issued;
      Core.Print(10 + issued);
      return {.id = issued};
    }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

choice Box { Pair(key: (bool, i32), item: Ticket), Missing }

fn Run() {
  var source: Ticket = {.id = 1};
  var box: Box = Box.Pair((true, 8), source);
  while (var .Pair((true, n: i32), x: Ticket) = box) {
    var .Pair((false, m: i32), y: Ticket) = box else {
      Core.Print(n);
      Core.Print(x.id);
      break;
    }
    Core.Print(m);
    Core.Print(y.id);
    break;
  }
  Core.Print(90);
}
