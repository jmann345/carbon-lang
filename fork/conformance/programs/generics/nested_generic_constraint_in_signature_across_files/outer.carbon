// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "outer";

interface Get(U: type) {
  fn F() -> U;
}

class Outer(T: type) {
  constraint Both(U: type) {
    extend require impls Get(T);
    extend require impls Get(U);
  }
}

fn First(generic T: type, generic U: type,
         generic V: Outer(T).Both(U) & Outer(U).Both(T)) -> T {
  return V.(Get(T).F)();
}
