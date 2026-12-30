// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "readers";

import Core library "io";

class Ticket {
  var id: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(1000 + self.id);
      return {.id = self.id + 10};
    }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

class BothBorrowed {
  fn Read(a: Ticket, b: Ticket) -> i32 { return a.id + b.id; }
}

class FirstCopied {
  fn Read(var a: Ticket, b: Ticket) -> i32 {
    a.id += 100;
    return a.id + b.id;
  }
}

class BothCopied {
  fn Read(var a: Ticket, var b: Ticket) -> i32 {
    a.id += 100;
    b.id += 200;
    return a.id + b.id;
  }
}
