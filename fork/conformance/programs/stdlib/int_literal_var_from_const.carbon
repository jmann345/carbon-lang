// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: fundamental types (bool, iN, fN)
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes in lowering when a `const i32` initializes a `var` of type `Core.IntLiteral`
// EXPECT-EXIT: 0

fn Run() -> i32 {
  var unused width: Core.IntLiteral = 2 as const i32;
  return 0;
}
