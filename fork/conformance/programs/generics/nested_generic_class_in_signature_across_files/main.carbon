// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a file calls a generic function of a library whose signature names a class nested in a generic class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   28
//
// The library "outer" defines a generic function whose parameter and result
// types are a class with parameters nested in a generic class. This file calls
// it with concrete types.

import Core library "io";
import library "outer";

fn Run() -> i32 {
  var a: Outer(i32).Inner(bool) = Outer(i32).Inner(bool).Make(28, true);
  var b: Outer(bool).Inner(i32) = Swap(a);
  Core.Print(b.u);
  return 0;
}
