// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes if a generic of a library calls a function that this file only names, and nothing here completes the type of its parameter
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//
// A generic function of a library calls another function of the library. That
// works however the file that uses the generic uses the other function.

import Core library "io";
import library "library";

fn Take[T: type](unused t: T) {}

fn Run() -> i32 {
  Take(Result.Get);
  Core.Print(CallGet(1 as i32));
  return 0;
}
