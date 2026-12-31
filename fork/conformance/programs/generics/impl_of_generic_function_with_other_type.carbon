// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL the compiler stops at a `CHECK` if an impl needs a thunk for a function that has a compile-time parameter of its own
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//   42
//

import Core library "io";

interface Repeat {
  fn Times(self, generic N: i32, by: i32) -> i32;
}

class Two {
  impl as Repeat {
    fn Times(unused self, generic N: i32, by: i64) -> i32 {
      return if by == 3 then N * 6 else 0;
    }
  }
}

fn Seven[T: Repeat](x: T) -> i32 { return x.(Repeat.Times)(7, 3); }

fn Run() {
  let two: Two = {};
  Core.Print(two.(Repeat.Times)(7, 3));
  Core.Print(Seven(two));
}
