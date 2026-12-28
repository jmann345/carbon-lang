// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: LINK-FAIL the functions of the `impl`s for two C++ classes that are local to their files have one symbol
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// Each library has its own class `Local` in an unnamed namespace. Clang gives both
// the same mangled name, because no other file can use such a class. The symbol
// of the `impl` would have to say which file it is for.

import Core library "io";
import library "one";
import library "two";

fn Run() -> i32 {
  Core.Print(One());
  Core.Print(Two());
  return 0;
}
