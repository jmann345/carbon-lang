// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   40
//   3
//   78
//   70
//   0
//   70
//   8
//
// Generic functions of a library match literals, for several types.

import Core library "io";
import library "rows";

fn Run() {
  let a: Slot(i32) = Slot(i32).Empty;
  let b: Slot(i64) = Slot(i64).Full(5);
  let c: Slot(bool) = Slot(bool).Full(true);
  Core.Print(Three((a, 0, true)));
  Core.Print(Three((b, 1, false)));
  Core.Print(Three((c, 4, false)));
  Core.Print(Three((a, 9, true)));
  Core.Print(Nested(((a, 7), 8)));
  Core.Print(Nested(((c, 7), 9)));
  Core.Print(Nested(((b, 6), 8)));
  Core.Print(Holder(bool).Count(c, 7));
  Core.Print(Holder(i64).Count(b, 8));
}
