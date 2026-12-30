// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "relay";

export import library "base";

alias IntId = Outer(i32).Key.Id;
alias BoolId = Outer(bool).Key.Id;

class Item {}
impl Item as Outer(i32).Key {
  fn Id() -> i32 { return 11; }
}
impl Item as Outer(bool).Key {
  fn Id() -> i32 { return 23; }
}
