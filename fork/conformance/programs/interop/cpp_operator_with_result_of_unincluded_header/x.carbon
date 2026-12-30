// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "x";

class X { var v: i32; }

impl X as Core.AddWith(i32) where .Result = i32 {
  fn Op(self, other: i32) -> i32 { return self.v + other; }
}
// C++ only has a type for this result if a file includes `<string_view>`.
impl X as Core.AddWith(f64) where .Result = str {
  fn Op(unused self, unused other: f64) -> str { return "text"; }
}
