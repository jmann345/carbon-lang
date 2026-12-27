// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Libraries
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   105
//   207
//
// Only the enclosing class name distinguishes the type arguments.
// Separate calls make the result independent of local destruction order.

import Core library "io";

class Left { class Tag { var n: i32; } }
class Right { class Tag { var n: i32; } }
class Cell(T: type) { var value: T; }

impl Cell(Left.Tag) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(100 + self.value.n); }
}
impl Cell(Right.Tag) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(200 + self.value.n); }
}

fn First() { var unused a: Cell(Left.Tag) = {.value = {.n = 5}}; }
fn Second() { var unused b: Cell(Right.Tag) = {.value = {.n = 7}}; }

fn Run() {
  First();
  Second();
}
