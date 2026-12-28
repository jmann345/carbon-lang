// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib";

class Outer(T: type) {
  interface Named {
    fn Name() -> i32;
  }
}

class Item {}
impl Item as Outer(i32).Named {
  fn Name() -> i32 { return 5; }
}
