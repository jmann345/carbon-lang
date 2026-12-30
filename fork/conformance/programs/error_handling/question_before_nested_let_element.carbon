// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   3
//   12356
//
// The nested pattern binds (b, 5) as a single pair. On the success path
// through o?, the conversion of a still precedes the conversion of b,
// even though the latter is two tuple literals deep.

import Core library "io";

class Reader { var n: i32; }
impl Reader as Core.ImplicitAs(i32) {
  fn Convert(self) -> i32 {
    Core.Print(self.n);
    return self.n;
  }
}

fn Show(o: Core.Optional(i32)) -> Core.Optional(i32) {
  var a: Reader = {.n = 1};
  var b: Reader = {.n = 3};
  let (first: i32, k: i32, (pair: (i32, i32), last: i32)) =
      (a, o?, ((b, 5), 6));
  Core.Print(10000 * first + 1000 * k + 100 * pair.0 + 10 * pair.1 + last);
  return Core.Optional(i32).None();
}

fn Run() { Show(Core.Optional(i32).Some(2)).HasValue(); }
