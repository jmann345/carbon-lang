// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL an independent type parameter prevents a choice from owning a fixed class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   0
//   1004
//   1014
//   14
//   24
//   -24
//   -14
//   257
//   257
//   0
//   0
//   -4
//
// The fixed alternative is owned. The unconstrained alternative uses
// only i32 here. Neither the scalar nor the tag has cleanup.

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

choice Data(T: type) { Idle, Fixed(t: Ticket), Plain(value: T) }

fn Show(s: Data(i32)) {
  match (s) {
    case .Idle => { Core.Print(0); }
    case .Fixed(t: Ticket) => { Core.Print(t.id); }
    case .Plain(n: i32) => { Core.Print(n); }
  }
}

fn Pair(var first: Data(i32)) {
  var second: Data(i32) = first;
  Show(first);
  Show(second);
}

fn Run() {
  var t: Ticket = {.id = 4};
  Pair(Data(i32).Idle);
  Pair(Data(i32).Fixed(t));
  Pair(Data(i32).Plain(257));
  Pair(Data(i32).Idle);
}
