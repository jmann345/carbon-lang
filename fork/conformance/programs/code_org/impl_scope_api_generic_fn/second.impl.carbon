// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "sum";

private class W { var n: i32; }
impl W as HasG { fn G(self) -> i32 { return self.n + 3; } }

fn CallSecond() -> i32 {
  let w: W = {.n = 0};
  return Sum(w, 5);
}
