// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "own";

import library "x";

class Own {
  var n: i32;
}

impl X as Core.AddAssignWith(Own*) {
  fn Op(ref self, other: Own*) { self.v = self.v + other->n; }
}
