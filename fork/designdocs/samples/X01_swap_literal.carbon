// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// DESIGN-DOCS-SAMPLE: docs/design/assignment.md, "Tuples, structs, choice types, and data classes", quote
// EXPECT-STDOUT:
//   2
//   1
//   2
//   1
// QUOTE: With `t` holding `(1, 2)`, `t = (t.1, t.0);` leaves `(2, 1)`
// A tuple and a struct swap written as a literal. The result is that of the
// answer the leads gave on issue 686: a temporary is initialized from the
// right-hand side, and then moved to the destination.

import Core library "io";

fn Run() -> i32 {
  var t: (i32, i32) = (1, 2);
  t = (t.1, t.0);
  Core.Print(t.0);
  Core.Print(t.1);
  var s: {.a: i32, .b: i32} = {.a = 1, .b = 2};
  s = {.a = s.b, .b = s.a};
  Core.Print(s.a);
  Core.Print(s.b);
  return 0;
}
