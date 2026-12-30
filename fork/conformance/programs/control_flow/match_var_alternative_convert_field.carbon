// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   90
//   51
//   -4
//   90
//   51
//   4
//   -4
//   90
//
// Observe the current converted-payload path separately. The first
// key fails before the old outer var has made anything. The inner
// var converts before the same key fails. A rejected guard observes
// the completed conversion and cleanup runs before the fallback.

import Core library "io";

class Ticket {
  var id: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.id = self.id}; } }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

choice Token { Start, End }
impl Token as Core.ImplicitAs(Ticket) {
  fn Convert(unused self) -> Ticket {
    Core.Print(51);
    return {.id = 4};
  }
}

choice Box { Pair(t: Token, key: bool), Missing }
impl Box as Core.Copy {
  fn Op(unused self) -> Box {
    Core.Print(79);
    return Box.Pair(Token.End, true);
  }
}

fn Reject(t: Ticket) -> bool {
  Core.Print(t.id);
  return false;
}

fn Whole(box: Box) {
  match (box) {
    case var .Pair(t: Ticket, true) if (Reject(t)) => { Core.Print(91); }
    default => { Core.Print(90); }
  }
}

fn Field(box: Box) {
  match (box) {
    case .Pair(var t: Ticket, true) if (Reject(t)) => { Core.Print(92); }
    default => { Core.Print(90); }
  }
}

fn Run() {
  Whole(Box.Pair(Token.Start, false));
  Field(Box.Pair(Token.Start, false));
  Whole(Box.Pair(Token.Start, true));
}
