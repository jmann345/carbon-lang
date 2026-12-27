// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "sum";

interface HasG { fn G(self) -> i32; }

fn Sum[T: HasG](x: T, n: i32) -> i32 {
  if (n == 0) {
    return 0;
  }
  return x.G() + Sum(x, n - 1);
}

fn CallFirst() -> i32;
fn CallSecond() -> i32;
