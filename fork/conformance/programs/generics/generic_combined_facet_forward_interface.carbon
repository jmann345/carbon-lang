// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when an `if` expression's result has a facet type formed with `&` that names an interface defined only after the `if` expression
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   14
//
// A value of a facet type has a fixed representation, so a facet type can be
// the type of an `if` expression's result even when one of its interfaces is
// only declared at that point.

import Core library "io";

interface J;
interface I {}

fn F[T: J & I](p: T*) -> T* {
  var q: (if true then T else T)* = p;
  return q;
}

interface J {}
impl i32 as I {}
impl i32 as J {}

fn Run() -> i32 {
  var n: i32 = 14;
  Core.Print(*F(&n));
  return 0;
}
