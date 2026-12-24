// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes in lowering when a file uses a generic function of a library that makes an object of a Carbon class with a C++ base class and virtual functions
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   4
//
// Lowering makes all constants of the library again for this file. One of them is
// the address of the vtable of `Tile`, and Clang can't build that vtable from the
// C++ AST of this file.

import Core library "io";
import Cpp;
import library "shapes";

fn Run() -> i32 {
  let t: (i32, i32) = Twice(3 as i32);
  Core.Print(t.1);
  Core.Print(SidesOfTile());
  return 0;
}
