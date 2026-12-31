// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   4
//   1
//   6
//   1
//   2
//
// A struct converts to one with the same fields in another order, so a generic
// function deduces its types by the names of the fields. For an `impl`, the
// order is a part of the type.

import Core library "io";

fn Value[T: Core.Copy & Core.Destroy](s: {.a: T, .r: i32}) -> T { return s.a; }
fn Pattern[T: Core.Copy]({.a = a: T, .r = unused r: i32}) -> T { return a; }
fn Nested[T: Core.Copy & Core.Destroy, U: Core.Copy & Core.Destroy](
    s: {.a: T, .b: {.c: U, .d: T}, .e: (U, T)}) -> U {
  return s.b.c;
}

interface Order { fn Get(self) -> i32; }
impl forall [T: Core.Copy] {.a: T, .b: i32} as Order {
  fn Get(unused self) -> i32 { return 1; }
}
impl forall [T: Core.Copy] {.b: i32, .a: T} as Order {
  fn Get(unused self) -> i32 { return 2; }
}

fn Run() {
  Core.Print(Value({.r = 2 as i32, .a = 7 as i32}));
  var other_order: {.r: i32, .a: i32} = {.r = 3, .a = 4};
  Core.Print(Value(other_order));
  Core.Print(Pattern({.r = 2, .a = 1 as i32}));
  let nested: {.e: (i32, bool), .b: {.d: bool, .c: i32}, .a: bool} =
      {.e = (5, true), .b = {.d = true, .c = 6}, .a = false};
  Core.Print(Nested(nested));

  let ab: {.a: i32, .b: i32} = {.a = 1, .b = 2};
  Core.Print(ab.(Order.Get)());
  let ba: {.b: i32, .a: i32} = {.b = 1, .a = 2};
  Core.Print(ba.(Order.Get)());
}
