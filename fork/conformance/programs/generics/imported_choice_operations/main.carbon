// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   102
//   112
//   22
//   37
//   -22
//   0
//   2
//   -12
//   -2
//
// The library supplies the operations for Letter in Route. Copy the
// active ticket, then check that copying Empty touches no ticket.

import Core library "io";
import library "values";

fn ReadCopy(source: Letter) {
  var copy: Letter = Route.Clone(source);
  match (copy) {
    case .Full(t: Ticket, code: i32) => {
      Core.Print(t.id);
      Core.Print(code);
    }
    case .Empty => { Core.Print(0); }
  }
}

fn Run() {
  var first: Ticket = {.id = 2};
  var sent: Letter = Letter.Full(first, 37);
  ReadCopy(sent);
  ReadCopy(Letter.Empty);
  Core.Print(first.id);
}
