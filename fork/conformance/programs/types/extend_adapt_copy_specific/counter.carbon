// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "counter";

class Counter(Step: i32) {
  var n: i32;

  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n + Step}; }
  }
}
