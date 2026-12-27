// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// EXPECT-EXIT: 255
// EXPECT-STDOUT:
//   1
//   1
//
// Two struct values are equal when their fields with the same names are equal
// (docs/design/classes.md, "Operations performed field-wise"). The field
// names can come in another order, and the field types can differ when their
// values can be compared. The fields are compared in order and the comparison
// stops at the first field that decides it, so `C`'s own `Equal` runs once for
// each comparison below (it prints `1`).

import Core library "io";

class C {
  var v: i32;
}

impl C as Core.EqWith(C) {
  fn Equal(self, other: C) -> bool {
    Core.Print(self.v);
    return self.v == other.v;
  }
}

fn Run() -> i32 {
  let p: {.x: i32, .y: i32} = {.x = 2, .y = 3};
  let q: {.x: i32, .y: i32} = {.x = 2, .y = 3};
  let q2: {.x: i32, .y: i32} = {.x = 2, .y = 4};
  let rev: {.y: i32, .x: i32} = {.y = 3, .x = 2};
  let wide: {.x: i64, .y: i64} = {.x = 2, .y = 3};
  var r: i32 = 0;
  if (p == q) { r = r + 1; }
  if (p != q2) { r = r + 2; }
  if (not (p != q)) { r = r + 4; }
  if (p == rev) { r = r + 8; }
  if (p == wide) { r = r + 128; }
  let a: {.c: C, .d: C} = {.c = {.v = 1}, .d = {.v = 2}};
  let b: {.c: C, .d: C} = {.c = {.v = 9}, .d = {.v = 2}};
  if (not (a == b)) { r = r + 16; }
  if (a != b) { r = r + 32; }
  let n: {.s: {.k: i32}, .t: bool} = {.s = {.k = 1}, .t = true};
  let m: {.s: {.k: i32}, .t: bool} = {.s = {.k = 1}, .t = true};
  if (n == m) { r = r + 64; }
  return r;
}
