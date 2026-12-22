// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// KNOWN-FAIL: COMPILE-FAIL struct types have no `==`
// EXPECT-EXIT: 10
//
// Two values of a struct type are equal when all their fields are
// (docs/design/classes.md, "Operations performed field-wise").

fn Same(a: {.x: i32, .y: i32}, b: {.x: i32, .y: i32}) -> i32 {
  return if a == b then 1 else 0;
}

fn Run() -> i32 {
  return 10 * Same({.x = 2, .y = 3}, {.x = 2, .y = 3}) +
         Same({.x = 2, .y = 3}, {.x = 2, .y = 4});
}
