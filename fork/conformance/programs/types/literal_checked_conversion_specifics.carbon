// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   70
//   17
//   23
//   70
//   67
//   11
//   70
//   17
//
// Two specifics select different conversions of the first element.
// Each conversion runs once before Next, also on reuse of the first.

import Core library "io";

class Left { var digit: i32; }
class Right { var digit: i32; }

impl Left as Core.ImplicitAs(i32) {
  fn Convert(self) -> i32 {
    Core.Print(10 + self.digit);
    return self.digit;
  }
}

impl Right as Core.ImplicitAs(i32) {
  fn Convert(self) -> i32 {
    Core.Print(20 + self.digit);
    return 9 - self.digit;
  }
}

fn Next() -> i32 {
  Core.Print(70);
  return 7;
}

fn Check[T: Core.ImplicitAs(i32)](x: T) {
  var pair: (i32, i32) = (x, Next());
  Core.Print(10 * pair.0 + pair.1);
}

fn Run() -> i32 {
  var first: Left = {.digit = 1};
  var second: Right = {.digit = 3};
  Check(first);
  Check(second);
  Check(first);
  return 0;
}
