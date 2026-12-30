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
//
// Each source prints 100 plus its digit. Its user-defined conversion
// prints the digit before the next source is evaluated. Neither source
// changes after it is made.

import Core library "io";

class Reader { var digit: i32; }

fn MakeReader(digit: i32) -> Reader {
  Core.Print(100 + digit);
  return {.digit = digit};
}

impl Reader as Core.ImplicitAs(i32) {
  fn Convert(self) -> i32 {
    Core.Print(self.digit);
    return self.digit;
  }
}

fn Run() -> i32 {
  let (d: i32, e: i32) = (MakeReader(1), MakeReader(2));
  return 10 * d + e - 12;
}
