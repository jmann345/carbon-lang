// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 42
//
// The template argument supplies the concrete width and its conversion.
// The constraint by itself doesn't require a compile-time conversion.

fn Add[T: Core.ImplicitAs(Core.IntLiteral)](
    template width: T, values: array(i32, width)) -> i32 {
  return values[0] + values[1];
}

fn Run() -> i32 {
  return Add(2 as i32, (8, 9)) + Add(3 as i64, (12, 13, 14));
}
