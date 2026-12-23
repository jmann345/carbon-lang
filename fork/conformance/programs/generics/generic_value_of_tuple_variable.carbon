// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: RUN-FAIL the value of a variable of type `T` in a generic is wrong if `T` is a tuple with a class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   4
//
// A generic copies its argument into a variable and uses the value of that
// variable. A value of a tuple type is made from the values of the elements
// (docs/design/values.md, "Value expressions"), also in a generic, which does
// not know that `T` is a tuple.

import Core library "io";

class C { var id: i32; var padding: i64; }
impl C as Core.Copy {
  fn Op(self) -> C { return {.id = self.id, .padding = self.padding}; }
}

fn CopyTwice[T: Core.Copy & Core.Destroy](x: T) -> T {
  var variable: T = x;
  let value: T = variable;
  return value;
}

fn Run() -> i32 {
  let c: C = {.id = 3, .padding = 0};
  let pair: (C, i32) = CopyTwice((c, 4 as i32));
  Core.Print(pair.0.id);
  Core.Print(pair.1);
  return 0;
}
