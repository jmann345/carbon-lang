// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "tickets";
import Core library "io";

class Ticket {
  var id: i32;
  fn Borrow(self) -> val Self { return self; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn Pick[template T: type](first: bool, x: T, y: T) -> val T {
  let selected: T = if first then x.Borrow() else y.Borrow();
  return selected;
}

// Instantiate in this library and return the borrowed value across files.
fn Select(first: bool, x: Ticket, y: Ticket) -> val Ticket {
  return Pick(first, x, y);
}
