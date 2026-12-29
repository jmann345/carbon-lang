// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a static member of a generic class has a class of this class as its type
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//
// A static member of a generic class is an object of a class that is declared in
// the generic class.

import Core library "io";

class Outer(T: type) {
  class Inner { var n: i32; }
  static var inner: Inner = {.n = 5};
}

fn Run() {
  Core.Print(Outer(i32).inner.n);
}
