// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes in lowering when a file uses a generic function of a library that has a C++ class with virtual functions
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// Neither the generic function nor this file use C++. Lowering declares the
// vtables of the library's C++ classes with the code generator of this file,
// whose C++ AST doesn't have them. Clang then looks up the position of the class
// in the sources of this file, where it can exist by chance.

import Core library "io";
import Cpp;
import library "shapes";

fn Run() -> i32 {
  let t: (i32, i32) = Twice(3 as i32);
  Core.Print(t.1);
  return 0;
}
