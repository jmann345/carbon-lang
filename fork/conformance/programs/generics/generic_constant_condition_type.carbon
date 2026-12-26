// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when an `if` expression with a constant condition chooses a type that depends on a generic parameter, as the type of a variable
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   6
//
// An `if` expression with a constant condition has the value of the chosen
// operand. In a generic, that can be a type that depends on a parameter, which
// is then the type of a variable in each specific.

import Core library "io";

fn Width[T: Core.Copy & Core.Destroy](x: T) -> T {
  var v: (if true then T else i64) = x;
  return v;
}

fn Run() -> i32 {
  Core.Print(Width(5 as i32));
  Core.Print(Width(6 as i64) as i32);
  return 0;
}
