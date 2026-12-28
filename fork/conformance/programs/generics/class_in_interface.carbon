// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a program uses a class that an interface declares
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// An interface has a scope, and a class can be declared in it.

import Core library "io";

interface Shape {
  class Side {
    var length: i32;
  }
}

fn Run() {
  let side: Shape.Side = {.length = 3};
  Core.Print(side.length);
}
