// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: function overloading (Carbon-native)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   425
//   423
//   78
//   42
//   42
//
// The fields of a struct pattern are matched by name, so a field with a default
// value can stand before one without.

import Core library "io";

fn Take({a: i32 = 1, b: i32}, c: i32 = 5) -> i32 {
  return a * 100 + b * 10 + c;
}
fn WithVar({a: i32 = 1, var b: i32} = {.a = 7, .b = 8}) -> i32 {
  return a * 10 + b;
}
fn OtherOrder({b: i32, a: i32 = 1}) -> i32 { return a * 10 + b; }
class C {
  fn Method(self, {a: i32 = 1, b: i32}) -> i32 { return a * 10 + b; }
}

fn Run() {
  Core.Print(Take({.a = 4, .b = 2}));
  Core.Print(Take({.b = 2, .a = 4}, 3));
  Core.Print(WithVar());
  Core.Print(OtherOrder({.a = 4, .b = 2}));
  let c: C = {};
  Core.Print(c.Method({.a = 4, .b = 2}));
}
