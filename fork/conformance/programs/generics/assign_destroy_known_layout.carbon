// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -1
//   2
//   4
//   -2
//
// Only the i32 specific has an observable destructor. Both have the same
// object layout. The assignment must select the destructor of its specific.

import Core library "io";

class Ticket(T: type) { var n: i32; }

impl Ticket(i32) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(-self.n); }
}

fn Replace[T: type](ref dst: Ticket(T), n: i32) { dst = {.n = n}; }

fn Run() -> i32 {
  var a: Ticket(i32) = {.n = 1};
  var b: Ticket(bool) = {.n = 3};
  Replace(ref a, 2);
  Core.Print(a.n);
  Replace(ref b, 4);
  Core.Print(b.n);
  return 0;
}
