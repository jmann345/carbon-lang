// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "x";

class X {
  var v: i32;
}

impl X as Core.AddWith(i32) where .Result = i32 {
  fn Op(self, other: i32) -> i32 { return 1000 + self.v + other; }
}

// C++ can convert a pointer to a bool, but it prefers the operator for Own*.
impl X as Core.AddWith(bool) where .Result = i32 {
  fn Op(self, unused other: bool) -> i32 { return 5000 + self.v; }
}
