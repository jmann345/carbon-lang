// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   123
//   1234
//   12345
//
// The compatible view is of a live integer. Both cast spellings preserve
// its value and the adapter's custom assignment reads that value.

import Core library "io";

class Accumulator {
  adapt i32;
  impl as Core.AssignWith(i32) {
    fn Op(ref self, digit: i32) {
      self as i32 = (self as i32) * 10 + digit;
    }
  }
}

fn Checked[T: Core.AssignWith(i32)](ref dst: T, digit: i32) {
  dst = digit;
}

fn Replay[template T: type](ref dst: T, digit: i32) {
  dst unsafe as Accumulator = digit;
}

fn Run() -> i32 {
  var n: i32 = 1;
  n as Accumulator = 2 as i32;
  Core.Print(n);
  n unsafe as Accumulator = 3 as i32;
  Core.Print(n);
  Checked(ref (n unsafe as Accumulator), 4);
  Core.Print(n);
  Replay(ref n, 5);
  Core.Print(n);
  return 0;
}
