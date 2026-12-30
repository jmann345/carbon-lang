// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: function overloading (Carbon-native)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   78
//   34
//   42
//   123
//
// A part of a `var` pattern can have a default value, and the first one too.

import Core library "io";

fn Tuple(var (a: i32 = 7, b: i32 = 8)) -> i32 {
  a += 0;
  return a * 10 + b;
}
fn Whole(var (a: i32 = 1, b: i32 = 2) = (7, 8)) -> i32 { return a * 10 + b; }
fn Struct(var {b: i32 = 7, a: i32 = 8}) -> i32 { return a * 10 + b; }
fn Nested(var ((a: i32, b: i32) = (5, 6), c: i32 = 8)) -> i32 {
  return a * 100 + b * 10 + c;
}

fn Run() {
  Core.Print(Tuple((1, 2)));
  Core.Print(Whole());
  Core.Print(Whole((3, 4)));
  Core.Print(Struct({.b = 2, .a = 4}));
  Core.Print(Nested(((1, 2), 3)));
}
