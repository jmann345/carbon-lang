// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   3
//   13
//   12
//
// This file has no C++, and it uses a generic function of a library that has. The
// generic function doesn't use C++. The library uses C++ functions, a destructor,
// variables, a constant object with the address of one, a static member, and the
// vtables of a C++ class and of a class that derives from it.

import Core library "io";
import library "counter";

fn Run() -> i32 {
  Core.Print(CountTo(5));
  let t: (i32, i32) = Twice(3 as i32);
  Core.Print(t.1);
  Core.Print(AddToTotal(2));
  Core.Print(IdOfItem());
  return 0;
}
