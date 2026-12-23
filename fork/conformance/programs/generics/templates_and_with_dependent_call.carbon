// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes on `true and` in a template if the other operand depends on a parameter
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// `and` and `or` with a constant and a call that depends on a template
// parameter.

import Core library "io";

fn One[T: Core.Copy](unused x: T) -> i32 { return 1; }

fn Test[template T: Core.Copy](x: T) {
  if (true and One(x) == 1) { Core.Print(1); }
  if (false or One(x) == 1) { Core.Print(2); }
}

fn Run() -> i32 {
  Test(1 as i32);
  return 0;
}
