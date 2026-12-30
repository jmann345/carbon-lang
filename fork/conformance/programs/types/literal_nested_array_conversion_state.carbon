// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   101
//   22
//   102
//   33
//   103
//   44
//   104
//   1234
//   5
//
// Each conversion advances the counter for the next source, including
// across rows. Deferring all conversions to the end gives 1111.

import Core library "io";

var counter: i32 = 1;
class Sample { var before: i32; }

fn Save(id: i32) -> Sample {
  Core.Print(10 * id + counter);
  return {.before = counter};
}

impl Sample as Core.ImplicitAs(i32) {
  fn Convert(self) -> i32 {
    Core.Print(100 + self.before);
    counter += 1;
    return self.before;
  }
}

fn Run() -> i32 {
  var rows: array(array(i32, 2), 2) =
      ((Save(1), Save(2)), (Save(3), Save(4)));
  Core.Print(1000 * rows[0][0] + 100 * rows[0][1] +
             10 * rows[1][0] + rows[1][1]);
  Core.Print(counter);
  return 0;
}
