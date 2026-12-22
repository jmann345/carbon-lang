// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: conditions
// KNOWN-FAIL: COMPILE-FAIL an `if` expression with an arm that calls a function returning a generic `T` is a semantics TODO
// EXPECT-EXIT: 42
//
// An arm of an `if` expression calls a function that returns a value of a
// generic type: the arms are arbitrary expressions, and only the selected one
// is evaluated (docs/design/expressions/if.md, "Syntax" and "Semantics").

fn GetOr[T: Core.Copy & Core.Destroy](x: Core.Optional(T), other: T) -> T {
  return if x.HasValue() then x.Get() else other;
}

fn Run() -> i32 {
  let two: i32 = 2;
  return GetOr(Core.Optional(i32).Some(40), two) +
         GetOr(Core.Optional(i32).None(), two);
}
