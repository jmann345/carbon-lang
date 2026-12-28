// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   4
//
// Lowering makes all constants of the library again for this file. One of them is
// the address of the vtable of `Tile`, which only Clang can declare. This file
// has no C++, so there is no Clang code generator for it.

import Core library "io";
import library "shapes";

fn Run() -> i32 {
  let t: (i32, i32) = Twice(3 as i32);
  Core.Print(t.1);
  Core.Print(SidesOfTile());
  return 0;
}
