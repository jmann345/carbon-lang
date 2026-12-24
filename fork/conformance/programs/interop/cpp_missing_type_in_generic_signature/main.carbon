// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: LINK-FAIL the C++ thunk that a generic function of another library calls is not emitted
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//
// A generic function of a library returns a class with a field of a C++ type that
// this file does not declare. This file doesn't use the field, so it compiles. What
// is missing is the code for the C++ function that the generic function calls.
// `--share-cpp-ast` gives the expected result.

import Core library "io";
import Cpp;
import library "box";

fn Run() -> i32 {
  Core.Print(Wrap(7 as i32).t);
  return 0;
}
