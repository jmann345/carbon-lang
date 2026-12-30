// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   101
//   201
//   102
//   202
//   103
//   203
//   123
//   -203
//   -103
//   -202
//   -102
//   -201
//   -101
//
// Source 102 is the last element of the inner tuple. Its conversion to
// Ticket 202 must finish before source 103. Each source and ticket lives
// until the end of the binding scope, then dies in reverse order.

import Core library "io";

class Source {
  var n: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(100 + self.n)); }
  }
}

class Ticket {
  var n: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(200 + self.n)); }
  }
}

fn Make(n: i32) -> Source {
  Core.Print(100 + n);
  return {.n = n};
}

impl Source as Core.ImplicitAs(Ticket) {
  fn Convert(self) -> Ticket {
    Core.Print(200 + self.n);
    return {.n = self.n};
  }
}

fn Run() {
  let ((a: Ticket, b: Ticket), c: Ticket) = ((Make(1), Make(2)), Make(3));
  Core.Print(100 * a.n + 10 * b.n + c.n);
}
