// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";
import library "base";

private class Token {}
impl Token as Op(i32) {}
impl Token as Op(bool) {}

impl Wrap(typeof(Token.(Op(i32).Get))) as HasId {
  fn Id() -> i32 { return 21; }
}
impl Wrap(typeof(Token.(Op(bool).Get))) as HasId {
  fn Id() -> i32 { return 22; }
}

fn MakeB() -> Wrap(typeof(Token.(Op(i32).Get))) { return {}; }
fn MakeOtherB() -> Wrap(typeof(Token.(Op(bool).Get))) { return {}; }
