// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

private class Worker {
  fn Calc(a: i32, b: i32) -> i32;
}

fn CallA() -> i32 {
  return Worker.Calc(7, 4);
}
