// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// EXPECT-EXIT: 63
// EXPECT-STDOUT:
//   5
//   3
//   6
//
// Struct types that name a generic parameter are compared field by field once
// the parameter is known (docs/design/classes.md, "Operations performed
// field-wise"): a struct with a `T` field, a struct built in one generic
// function and compared in another, and a struct field of a generic class.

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

fn SEq[T: Core.Eq](a: {.x: T, .y: i32}, b: {.x: T, .y: i32}) -> bool {
  return a == b;
}

fn Inner[U: Core.Eq](a: U, b: U) -> bool { return a == b; }

fn Outer[T: Core.Eq](x: T, y: T) -> bool {
  let a: {.v: T, .w: i32} = {.v = x, .w = 1};
  let b: {.v: T, .w: i32} = {.v = y, .w = 1};
  return Inner(a, b);
}

class Box(T: type) {
  var s: {.t: T, .k: i32};
}

fn BoxEq[T: Core.Eq](p: Box(T), q: Box(T)) -> bool { return p.s == q.s; }

fn Run() -> i32 {
  var r: i32 = 0;
  if (SEq({.x = 4 as i32, .y = 1}, {.x = 4 as i32, .y = 1})) { r = r + 1; }
  // Compares `.x` through `C`'s own `Equal` (prints 5) and stops there.
  if (not SEq({.x = {.v = 5} as C, .y = 1}, {.x = {.v = 6} as C, .y = 1})) {
    r = r + 2;
  }
  if (Outer(7 as i32, 7 as i32)) { r = r + 4; }
  // Prints 3.
  if (Outer({.v = 3} as C, {.v = 3} as C)) { r = r + 8; }
  let p: Box(i32) = {.s = {.t = 2, .k = 1}};
  let q: Box(i32) = {.s = {.t = 2, .k = 1}};
  if (BoxEq(p, q)) { r = r + 16; }
  // Prints 6.
  let pc: Box(C) = {.s = {.t = {.v = 6}, .k = 1}};
  let qc: Box(C) = {.s = {.t = {.v = 6}, .k = 2}};
  if (not BoxEq(pc, qc)) { r = r + 32; }
  return r;
}
