// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// KNOWN-FAIL: COMPILE-FAIL an explicit conversion from `const i32` to `Core.IntLiteral` loses the constant array bound
// EXPECT-EXIT: 42

fn Run() -> i32 {
  var pair: array(i32, (2 as const i32) as Core.IntLiteral) = (17, 25);
  return pair[0] + pair[1];
}
