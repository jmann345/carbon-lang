// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   8
//
// The library "outer" defines a generic function whose constraint names two
// specifics of a named constraint with parameters nested in a generic class,
// `Outer(T).Both(U)` and `Outer(U).Both(T)`. This file calls it both ways.

import Core library "io";
import library "outer";

class X {}

impl X as Get(i32) {
  fn F() -> i32 { return 7; }
}

impl X as Get(i64) {
  fn F() -> i64 { return 8; }
}

fn Run() -> i32 {
  Core.Print(First(i32, i64, X));
  Core.Print(First(i64, i32, X) as i32);
  return 0;
}
