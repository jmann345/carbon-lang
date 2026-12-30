// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   101
//   1
//   102
//   2
//   103
//   3
//   104
//   4
//   1324
//
// The middle element has one binding. Convert its fields in the written
// order, y then x, before making the last element. The field names
// determine where the converted digits go.

import Core library "io";

class Reader { var n: i32; }

fn Make(n: i32) -> Reader {
  Core.Print(100 + n);
  return {.n = n};
}

impl Reader as Core.ImplicitAs(i32) {
  fn Convert(self) -> i32 {
    Core.Print(self.n);
    return self.n;
  }
}

fn Run() {
  let (a: i32, row: {.x: i32, .y: i32}, b: i32) =
      (Make(1), {.y = Make(2), .x = Make(3)}, Make(4));
  Core.Print(1000 * a + 100 * row.x + 10 * row.y + b);
}
