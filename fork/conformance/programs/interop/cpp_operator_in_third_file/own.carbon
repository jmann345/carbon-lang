// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "own";

import library "x";

class Own {
  var n: i32;
}

class Late {
  var n: i32;
}

// The orphan rule allows these in the file of Own.
impl X as Core.AddWith(Own) where .Result = i32 {
  fn Op(self, other: Own) -> i32 { return 100 + self.v + other.n; }
}
impl X as Core.AddWith(Own*) where .Result = i32 {
  fn Op(self, other: Own*) -> i32 { return 200 + self.v + other->n; }
}
impl X as Core.AddWith(Late) where .Result = Own {
  fn Op(self, other: Late) -> Own { return {.n = 300 + self.v + other.n}; }
}
impl X as Core.AddAssignWith(Own) {
  fn Op(ref self, other: Own) { self.v = self.v + other.n; }
}
impl X as Core.EqWith(Own) {
  fn Equal(self, other: Own) -> bool { return self.v == other.n; }
  fn NotEqual(self, other: Own) -> bool { return not (self.v == other.n); }
}
