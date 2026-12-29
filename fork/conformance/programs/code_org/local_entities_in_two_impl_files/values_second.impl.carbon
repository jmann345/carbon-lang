// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "values";

fn ClassSecond() -> i32 {
  class Local {
    extend impl as HasV where .V = 3 {}
    var n: i32;
  }
  let local: Local = {.n = 0};
  return Sum(local, 5);
}

fn LambdaSecond() -> i32 {
  return (fn () -> i32 { return 8; })();
}
