// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "base";

interface Key(A: type, B: type) {
  fn Id() -> i32;
}

class Outer(T: type) {
  class Inner(U: type) {
    constraint HasKey {
      extend require impls Key(T, U);
    }
  }
}

fn Read(generic A: type, generic B: type,
        generic V: Outer(A).Inner(B).HasKey) -> i32 {
  return V.(Key(A, B).Id)();
}
