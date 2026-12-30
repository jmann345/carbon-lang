// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "x";

class X {
  var v: i32;
}

impl X as Core.AddAssignWith(bool) {
  fn Op(ref self, unused other: bool) { self.v = 1000; }
}
