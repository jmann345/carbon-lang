// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// KNOWN-FAIL: COMPILE-FAIL a struct is compared with a struct literal through a function that takes the literal's integer fields at run time, where they cannot be converted
// EXPECT-EXIT: 7
//
// A struct value can be compared with a struct literal, field by field
// (docs/design/classes.md, "Operations performed field-wise", whose example
// this is).

fn Run() -> i32 {
  var p: {.x: i32, .y: i32} = {.x = 2, .y = 3};
  var r: i32 = 0;
  if (p == {.x = 2, .y = 3}) { r = r + 1; }
  if (p != {.x = 2, .y = 4}) { r = r + 2; }
  if ({.x = 2, .y = 4} != {.x = 5, .y = 3}) { r = r + 4; }
  return r;
}
