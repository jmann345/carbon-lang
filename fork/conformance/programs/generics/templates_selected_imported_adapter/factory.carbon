// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "factory";

import Core library "io";

class Ticket {
  adapt i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(self as i32)); }
  }
}

class Factory {
  fn Make(id: i32) -> Ticket {
    Core.Print(id);
    return (id + 0) as Ticket;
  }
}

fn Show(item: Ticket) { Core.Print(100 + (item as i32)); }
