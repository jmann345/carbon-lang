// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   103
//   206
//
// Each library has its own class `Local` in an unnamed namespace, with an `impl` for
// each. Clang gives both classes one name. `Count` is generic, so each library emits
// it with a weak symbol, and with one symbol for both, the linker would keep one.

import Core library "io";
import library "one";
import library "two";

fn Run() -> i32 {
  Core.Print(One());
  Core.Print(Two());
  Core.Print(CountOne(3));
  Core.Print(CountTwo(3));
  return 0;
}
