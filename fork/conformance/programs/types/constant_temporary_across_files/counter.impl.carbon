// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "counter";

fn Counter.Increment(ref self) -> i32 {
  self.n += 1;
  return self.n;
}

fn Counter.Get(self) -> i32 { return self.n; }
