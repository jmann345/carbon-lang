// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "counter";

class Counter {
  var n: i32;
  fn Get(self) -> i32 { return self.n; }
}

fn GetFrom(generic N: i32) -> i32 {
  var counter: Counter = {.n = N};
  return counter.Get();
}
