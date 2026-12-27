// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";

private class Worker(T: type) {
  fn Calc(a: i32, b: i32) -> i32 { return a + b; }
}

fn CallA[T: type](unused tag: T) -> i32 {
  return Worker(T).Calc(7, 4);
}
