// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   12
//   34
//   34
//   57
//   57
//
// An `impl` and its interface can use different patterns for a parameter of the
// same type: a binding of the whole, or bindings of its parts.

import Core library "io";

interface Pairs(T: type) {
  fn Whole(self, p: {.a: T, .b: (T, T)}) -> T;
  fn Parts(self, {.a = a: T, .b = (b: T, c: T)}) -> T;
}

class BindsParts {}
impl BindsParts as Pairs(i32) {
  fn Whole(unused self, {.a = a: i32, .b = (b: i32, c: i32)}) -> i32 {
    return a * b + c;
  }
  fn Parts(unused self, {.a = a: i32, .b = (b: i32, c: i32)}) -> i32 {
    return a * b + c;
  }
}

class BindsWhole {}
impl BindsWhole as Pairs(i32) {
  fn Whole(unused self, p: {.a: i32, .b: (i32, i32)}) -> i32 {
    return p.a * p.b.0 + p.b.1;
  }
  fn Parts(unused self, p: {.a: i32, .b: (i32, i32)}) -> i32 {
    return p.a * p.b.0 + p.b.1;
  }
}

fn Print[T: Pairs(i32)](x: T, a: i32, b: i32, c: i32) {
  Core.Print(x.(Pairs(i32).Whole)({.a = a, .b = (b, c)}));
  Core.Print(x.(Pairs(i32).Parts)({.a = a, .b = (b, c)}));
}

fn Run() {
  let parts: BindsParts = {};
  let whole: BindsWhole = {};
  Print(parts, 2, 5, 2);
  Print(whole, 4, 8, 2);
  Print(parts, 5, 11, 2);
}
