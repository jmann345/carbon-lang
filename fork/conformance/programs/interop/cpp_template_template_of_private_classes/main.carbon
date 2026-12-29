// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   3
//
// Two libraries have a private generic class of one name and another layout. The
// C++ template takes the generic class itself, and has an instance for each.

import Core library "io";
import library "a";
import library "b";

fn Run() {
  Core.Print(A());
  Core.Print(B());
}
