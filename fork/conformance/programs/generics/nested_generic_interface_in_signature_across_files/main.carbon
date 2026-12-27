// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a file calls a generic function of a library whose signature names an interface with parameters nested in a generic class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   78
//
// The library "outer" defines a generic function whose constraint names two
// specifics of an interface nested in a generic class, `Outer(T).I(U)` and
// `Outer(U).I(T)`. This file implements both for a class and calls it.

import Core library "io";
import library "outer";

class X {}

impl X as Outer(i32).I(bool) {
  fn F() -> i32 { return 7; }
}

impl X as Outer(bool).I(i32) {
  fn F() -> i32 { return 8; }
}

fn Run() -> i32 {
  Core.Print(CallBoth(i32, bool, X));
  return 0;
}
