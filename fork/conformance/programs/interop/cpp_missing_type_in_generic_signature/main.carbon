// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the compiler stops at a `CHECK` after the error for a C++ type that only the library declares, in the signature of a generic function
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//
// A generic function of a library returns a class with a field of a C++ type that
// this file does not declare. It is not used here, so nothing is missing.
// `--share-cpp-ast` gives the expected result.

import Core library "io";
import Cpp;
import library "box";

fn Run() -> i32 {
  Core.Print(Wrap(7 as i32).t);
  return 0;
}
