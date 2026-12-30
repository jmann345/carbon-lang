// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "own";

import library "x";

class Own { var n: i32; }

// C++ has no tuples, so it calls the operator for `const Own`, in both orders.
impl X as Core.AddWith(Own) where .Result = (i32, i32) {
  fn Op(self, other: Own) -> (i32, i32) { return (self.v, other.n); }
}
impl X as Core.AddWith(const Own) where .Result = i32 {
  fn Op(self, other: const Own) -> i32 { return self.v + other.n; }
}
impl X as Core.SubWith(const Own) where .Result = i32 {
  fn Op(self, other: const Own) -> i32 { return self.v - other.n; }
}
impl X as Core.SubWith(Own) where .Result = (i32, i32) {
  fn Op(self, other: Own) -> (i32, i32) { return (self.v, other.n); }
}
