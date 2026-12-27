// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "box";

class W { var n: i32; }
impl W as HasG { fn G(self) -> i32 { return self.n + 11; } }

fn CallFirst() -> i32 {
  let b: Box(W) = {.value = {.n = 0}};
  return b.Get(1);
}
