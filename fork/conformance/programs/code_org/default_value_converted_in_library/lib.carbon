// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib";

class Meters { var n: i32; }
impl i32 as Core.ImplicitAs(Meters) {
  fn Convert(self) -> Meters { return {.n = self}; }
}

fn Add(a: i32, b: Meters = 5 as i32) -> i32 { return a * 10 + b.n; }
