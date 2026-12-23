// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a file uses a generic function of a library that reads a field of a temporary object with a constant value
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   4
//
// A generic function of a library reads a field of a temporary object, whose
// value depends only on the function's parameter. This file uses the function
// with two arguments.

import Core library "io";
import library "counter";

fn Run() {
  Core.Print(FieldOf(3));
  Core.Print(FieldOf(4));
}
