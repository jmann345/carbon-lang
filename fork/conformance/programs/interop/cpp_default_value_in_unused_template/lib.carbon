// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib";

class Pair {
  var a: i32;
  var b: i64;
}
class Copied { var a: i32; }
impl Copied as Core.Copy {
  fn Op(self) -> Self { return {.a = self.a}; }
}
choice Answer { No, Yes }

fn TakeInt[T: type](unused x: T, b: i64 = 7) -> i32 { return b as i32; }
fn TakePair[T: type](unused x: T, p: Pair = {.a = 3, .b = 4}) -> i32 {
  return p.a;
}
fn TakeCopied[T: type](unused x: T, c: Copied = {.a = 3}) -> i32 {
  return c.a;
}
fn TakeArray[T: type](unused x: T, a: array(i16, 3) = (1, 2, 3)) -> i32 {
  return a[0] as i32;
}
fn TakeChoice[T: type](unused x: T, unused a: Answer = Answer.Yes) -> i32 {
  return 1;
}
fn TakeInDecltype[T: type](unused x: T, b: f64 = 1.5) -> f64 { return b; }
