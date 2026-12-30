// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "outer";

class Outer(T: type) {
  interface Key {
    fn Id() -> i32;
  }
}

fn Read(generic T: type, generic V: Outer(T).Key) -> i32 {
  return V.(Outer(T).Key.Id)();
}
