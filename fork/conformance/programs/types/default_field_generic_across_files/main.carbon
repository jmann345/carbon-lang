// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes on a literal that leaves out a field whose default depends on a parameter of a generic class of another library
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   13
//
// A field that a literal leaves out has its default value (docs/design/classes.md,
// "Defaults"). Here the default is a parameter of a generic class of a library,
// so it has the value of that parameter in each specific.

import Core library "io";
import library "box";

fn Id(n: i32) -> i32 { return n; }

fn Run() -> i32 {
  var b: Box(9) = {.a = 2};
  Core.Print(b.a + b.b);
  var c: Box(10) = {.a = Id(3)};
  Core.Print(c.a + c.b);
  return 0;
}
