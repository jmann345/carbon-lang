// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   103
//   206
//
// The two libraries have the text of one header, `local.h`. Each has its own class
// `Local`, because the namespace has no name. The position of the class is the same
// in both, so its name also has the library.

import Core library "io";
import library "one";
import library "two";

fn Run() -> i32 {
  Core.Print(CountOne(3));
  Core.Print(CountTwo(3));
  return 0;
}
