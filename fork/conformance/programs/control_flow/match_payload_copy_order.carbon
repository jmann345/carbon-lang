// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// KNOWN-FAIL: OUTPUT-MISMATCH a successful arm copies the first field after testing the second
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
// The pattern copies Ticket 2 into 3 before evaluating the expression
// for the next field. The comparison ends its temporary before the body.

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
  match (box) {
    case .Pair(var x: Ticket, 0 + ({.n = 50} as Key).n) => {
      Core.Print(x.id);
    }
    default => { Core.Print(90); }
  }
}
