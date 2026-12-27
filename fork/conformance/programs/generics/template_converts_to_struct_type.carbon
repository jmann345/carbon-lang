// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes on `x as {.a: i32}` in a template if a class implements `Core.As` for the struct type
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//
// A template converts an object of a type that depends on its parameter like any
// other function, once the type is known (docs/design/templates.md).

import Core library "io";

class Number { var n: i32; }
impl Number as Core.As({.a: i32, .b: i32}) {
  fn Convert(self) -> {.a: i32, .b: i32} { return {.a = self.n, .b = 1}; }
}

fn First[template T: type](x: T) -> i32 {
  let both: {.a: i32, .b: i32} = x as {.a: i32, .b: i32};
  return both.a;
}

fn Run() -> i32 {
  let number: Number = {.n = 7};
  Core.Print(First(number));
  return 0;
}
