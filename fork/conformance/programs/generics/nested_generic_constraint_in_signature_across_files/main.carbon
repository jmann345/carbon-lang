// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   21
//
// The library "outer" defines a generic function whose constraint names two
// specifics of a named constraint with parameters nested in a generic class,
// `Outer(T).C(U)` and `Outer(U).C(T)`, which require different interfaces.
// This file calls it both ways.

import Core library "io";
import library "outer";

class X {}

impl X as P(i32, bool) {
  fn F() -> i32 { return 1; }
}

impl X as P(bool, i32) {
  fn F() -> i32 { return 2; }
}

fn Run() -> i32 {
  Core.Print(Both(i32, bool, X));
  Core.Print(Both(bool, i32, X));
  return 0;
}
