// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   4
//
// Neither the generic function nor this file use C++, but the library has a C++
// class with virtual functions. This file can't declare its vtable and its
// destructor: the class is not in this file's C++ AST.

import Core library "io";
import Cpp;
import library "shapes";

fn Run() -> i32 {
  let t: (i32, i32) = Twice(3 as i32);
  Core.Print(t.1);
  Core.Print(SidesOfLocal());
  return 0;
}
