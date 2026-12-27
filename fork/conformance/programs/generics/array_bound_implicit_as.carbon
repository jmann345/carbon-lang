// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL a generic array bound converted through `T: Core.ImplicitAs(Core.IntLiteral)` is rejected as nonconstant
// EXPECT-EXIT: 42

fn Add[T: Core.ImplicitAs(Core.IntLiteral)](
    generic width: T, values: array(i32, width)) -> i32 {
  return values[0] + values[1];
}

fn Run() -> i32 {
  return Add(2 as i32, (8, 9)) + Add(3 as i64, (12, 13, 14));
}
