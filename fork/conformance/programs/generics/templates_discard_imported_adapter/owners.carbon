// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owners";

import Core library "io";

class Ticket(T: type) { adapt i32; }

impl Ticket(i32) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(-(self as i32)); }
}

impl Ticket(bool) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(-(100 + (self as i32))); }
}
