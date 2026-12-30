// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   15263748
//   12
//   34
//
// Making a source records its digit. Converting it records the digit plus
// four. Each conversion must precede the next call of Make, both in an array
// initializer and in a call. Neither source is ever mutated.

import Core library "io";

var trace: i32 = 0;

class Source { var digit: i32; }

fn Make(n: i32) -> Source {
  trace = 10 * trace + n;
  return {.digit = n};
}

impl Source as Core.ImplicitAs(i32) {
  fn Convert(self) -> i32 {
    trace = 10 * trace + (self.digit + 4);
    return self.digit;
  }
}

fn Pair(a: i32, b: i32) -> i32 { return 10 * a + b; }

var values: array(i32, 2) = (Make(1), Make(2));
let result: i32 = Pair(Make(3), Make(4));

fn Run() {
  Core.Print(trace);
  Core.Print(Pair(values[0], values[1]));
  Core.Print(result);
}
