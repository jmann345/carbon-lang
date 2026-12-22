// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: loops incl. range-based and C/C++ loop equivalents
// KNOWN-FAIL: COMPILE-FAIL a function that ends in `while (true)` is said to lack a `return`
// EXPECT-EXIT: 56
//
// A `while (true)` loop that only `return` leaves needs no `return` after it: a
// function must return before control flow can reach the end of its body
// (docs/design/control_flow/return.md, "Overview"), and here it cannot. The page
// does not say that the check looks at the condition; C++ compilers do.

fn NextMultiple(after: i32, factor: i32) -> i32 {
  var n: i32 = after;
  while (true) {
    ++n;
    if (n % factor == 0) { return n; }
  }
}

fn Run() -> i32 { return NextMultiple(50, 7); }
