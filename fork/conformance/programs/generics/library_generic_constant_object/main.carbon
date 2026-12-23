// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a generic function of a library makes a constant object of a class that the file which uses the function does not use
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   4
//
// A generic function of a library makes an object of a class of that library,
// and the value of the object depends only on the function's parameter. This file
// uses the function with two arguments and does not name the class.

import Core library "io";
import library "counter";

fn Run() {
  Core.Print(GetFrom(3));
  Core.Print(GetFrom(4));
}
