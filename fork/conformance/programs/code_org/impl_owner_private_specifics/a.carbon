// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";
import library "base";

private class Token {}
impl Token as Op(i32) {}

impl Wrap(typeof(Token.(Op(i32).Get))) as HasId {
  fn Id() -> i32 { return 11; }
}

fn MakeA() -> Wrap(typeof(Token.(Op(i32).Get))) { return {}; }
