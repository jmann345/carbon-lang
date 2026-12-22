// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes on a variable of type `const i32` that is initialized with an integer literal
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   10
//
// A variable of a `const` type is initialized with a literal that fits into the
// type. `const T` and `T` have the same representation and each converts to the
// other (docs/design/README.md, "`const`").

import Core library "io";

fn Run() -> i32 {
  var limit: const i32 = 10;
  Core.Print(limit);
  return 0;
}
