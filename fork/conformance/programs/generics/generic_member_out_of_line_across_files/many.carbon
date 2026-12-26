// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "many";

class Many(A: type, B: type, N: i32) {
  var a: A*;
  var b: B*;
  fn Count() -> i32;
  fn Next(self) -> i32;
}

fn Many(A: type, B: type, N: i32).Count() -> i32 { return N; }

fn Many(A: type, B: type, N: i32).Next(self) -> i32 {
  let a: A* = self.a;
  let b: B* = self.b;
  return if a == a and b == b then N + 1 else 0;
}
