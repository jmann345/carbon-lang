// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// EXPECT-EXIT: 31
//
// A struct is compared with a struct literal in any field order, and a tuple
// is ordered against a tuple literal, element by element (docs/design/tuples.md
// and docs/design/classes.md, "Operations performed field-wise").

fn Run() -> i32 {
  var p: {.x: i32, .y: i32} = {.x = 2, .y = 3};
  var r: i32 = 0;
  if (p == {.x = 2, .y = 3}) { r = r + 1; }
  if (p != {.x = 2, .y = 4}) { r = r + 2; }
  if ({.y = 3, .x = 2} == p) { r = r + 4; }
  var t: (i32, i64) = (1, 2);
  if (t < (1, 3)) { r = r + 8; }
  if ((0, 5) <= t) { r = r + 16; }
  if (t > (1, 2)) { r = r + 32; }
  return r;
}
