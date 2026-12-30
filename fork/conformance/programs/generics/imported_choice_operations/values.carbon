// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "values";

import Core library "io";

class Ticket {
  var id: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(100 + self.id);
      return {.id = self.id + 10};
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.id); }
  }
}

choice Message(T: Core.Copy & Core.Destroy) {
  Empty,
  Full(ticket: Ticket, code: T)
}

class Courier(T: Core.Copy & Core.Destroy) {
  fn Clone(source: T) -> T { return source.(Core.Copy.Op)(); }
}

alias Letter = Message(i32);
alias Route = Courier(Letter);
