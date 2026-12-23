// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "counter";

import Core library "io";

class Counter {
  var n: i32;
  fn Increment(ref self) -> i32;
  fn Get(self) -> i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.n); }
  }
}

// Each specific is lowered in the file that calls the function.
fn IncrementFrom(generic N: i32) -> i32 {
  return ({.n = N} as Counter).Increment();
}
