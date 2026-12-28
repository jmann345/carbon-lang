// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// KNOWN-FAIL: COMPILE-FAIL a template that calls a user's `impl` of `Core.As` for a tuple crashes the compiler, which reads the elements of the call's result as if it were a value
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   5
//
// `x as (i32, i32)` calls the `impl` of `Core.As` for the class of `x`
// (docs/design/expressions/as_expressions.md, "Extensibility"). In the
// definition of the template, the type of the result is known, but not whether
// it is a new object or a value.

import Core library "io";

class Number { var n: i32; }
impl Number as Core.As((i32, i32)) {
  fn Convert(self) -> (i32, i32) { return (self.n, self.n + 1); }
}

fn Second[template T: type](x: T) -> i32 {
  let pair: (i32, i32) = x as (i32, i32);
  Core.Print(pair.0);
  return pair.1;
}

fn Run() {
  let four: Number = {.n = 4};
  Core.Print(Second(four));
}
