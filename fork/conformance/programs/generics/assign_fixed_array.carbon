// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -2
//   -1
//   21
//   -1
//   -2
//
// A fixed-size array has the same layout for every type argument.
// Its old elements die in reverse order after the right side reads both.

import Core library "io";

class Key(T: type) {
  var n: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.n); }
  }
}

fn Swap[T: type](ref a: array(Key(T), 2)) {
  a = ({.n = a[1].n}, {.n = a[0].n});
}

fn Run() -> i32 {
  var a: array(Key(i32), 2) = ({.n = 1}, {.n = 2});
  Swap(ref a);
  Core.Print(a[0].n * 10 + a[1].n);
  return 0;
}
