// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "box";

interface HasG { fn G(self) -> i32; }

class Box(T: HasG) {
  fn Get(self, n: i32) -> i32 {
    if (n == 0) {
      return 0;
    }
    return self.value.G() + self.Get(n - 1);
  }
  var value: T;
}

fn CallFirst() -> i32;
fn CallSecond() -> i32;
