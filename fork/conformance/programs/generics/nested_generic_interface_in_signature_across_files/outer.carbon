// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "outer";

class Outer(T: type) {
  interface I(U: type) {
    fn F() -> i32;
  }
}

fn CallBoth(generic T: type, generic U: type,
            generic V: Outer(T).I(U) & Outer(U).I(T)) -> i32 {
  return V.(Outer(T).I(U).F)() * 10 + V.(Outer(U).I(T).F)();
}
