// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --optimize=none
// KNOWN-FAIL: OUTPUT-MISMATCH the functions of the `impl`s for two C++ classes that are local to their files have one symbol, so the program calls the wrong one
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   103
//   206
//
// Each library has its own class `Local` in an unnamed namespace. Clang gives both one
// name, because no other file can use such a class. `Count` is generic, so each
// library emits it with a weak symbol, and the linker keeps one. If it isn't generic,
// the linker reports the second one.

import Core library "io";
import library "one";
import library "two";

fn Run() -> i32 {
  Core.Print(CountOne(3));
  Core.Print(CountTwo(3));
  return 0;
}
