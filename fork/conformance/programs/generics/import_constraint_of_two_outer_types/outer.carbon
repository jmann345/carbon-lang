// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "outer";

interface Key(T: type) {
  fn Id() -> i32;
}

class Outer(T: type) {
  constraint HasKey {
    extend require impls Key(T);
  }
}

fn Read(generic T: type, generic V: Outer(T).HasKey) -> i32 {
  return V.(Key(T).Id)();
}
