// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — importing C++ templates, instantiating on Carbon types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a file without C++ uses a generic function that calls C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//
// A library hides a C++ function behind a generic function. The file that uses
// it has no C++ in it and does not need to know, as with a function that is not
// generic.

import Core library "io";
import library "scale";

fn Run() -> i32 {
  Core.Print(Scale(true, 21));
  return 0;
}
