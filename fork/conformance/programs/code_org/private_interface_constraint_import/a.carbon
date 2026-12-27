// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

private interface Op { fn Do(a: i32, b: i32) -> i32; }

impl i32 as Op {
  fn Do(a: i32, b: i32) -> i32 { return a + b; }
}

fn CallA(generic T: Op) -> i32 { return T.Do(7, 4); }
