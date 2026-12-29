// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL the generic choice rejects a copyable class with a destructor
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1001
//   1011
//   11
//   21
//   -21
//   -11
//   -1
//
// The choice requires Copy. The concrete payload also needs cleanup.

import Core library "io";

class Ticket {
  var id: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(1000 + self.id);
      return {.id = self.id + 10};
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.id); }
  }
}

choice Slot(T: Core.Copy) { Empty, Full(value: T) }

fn Show(s: Slot(Ticket)) {
  match (s) {
    case .Empty => { Core.Print(0); }
    case .Full(t: Ticket) => { Core.Print(t.id); }
  }
}

fn Run() {
  var t: Ticket = {.id = 1};
  var first: Slot(Ticket) = Slot(Ticket).Full(t);
  var second: Slot(Ticket) = first;
  Show(first);
  Show(second);
}
