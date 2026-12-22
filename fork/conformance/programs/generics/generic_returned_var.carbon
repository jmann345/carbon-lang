// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a generic function with a `returned var` is used
// EXPECT-EXIT: 9
//
// A generic function builds its result in a variable of type `T` and returns it
// with `return var;` (docs/design/control_flow/return.md, "`returned var`").

fn Larger[T: Core.Ordered & Core.Copy & Core.Assign & Core.Destroy]
    (a: T, b: T) -> T {
  returned var result: T = a;
  if (result < b) { result = b; }
  return var;
}

fn Run() -> i32 {
  let three: i32 = 3;
  let nine: i32 = 9;
  return Larger(three, nine);
}
