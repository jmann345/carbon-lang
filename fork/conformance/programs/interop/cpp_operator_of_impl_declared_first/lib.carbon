// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib";

class Length { var n: i32; }

impl Length as Core.AddWith(Length) where .Result = i32;
impl Length as Core.AddWith(Length) where .Result = i32 {
  fn Op(self, other: Length) -> i32 { return self.n + other.n; }
}
