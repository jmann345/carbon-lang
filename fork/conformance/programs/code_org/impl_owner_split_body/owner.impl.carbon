// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "owner";

fn Item.Bump(self) -> i32 { return self.n + 3; }
fn Bias() -> i32 { return 20; }

fn RoundTrip(n: i32) -> i32 {
  return Make(n).(HasValue.Read)() +
         Wrap(typeof(Token.(Op.Get))).(HasValue.Tag)();
}
