// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "outer";

interface P(A: type, B: type) {
  fn F() -> i32;
}

class Outer(T: type) {
  constraint C(U: type) {
    extend require impls P(T, U);
  }
}

fn Both(generic T: type, generic U: type,
        generic V: Outer(T).C(U) & Outer(U).C(T)) -> i32 {
  return V.(P(T, U).F)() * 10 + V.(P(U, T).F)();
}
