// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   34
//   8
//   34
//   8
//
// Convert the first source to i32 before Write mutates it. Destination
// order is reversed. The function and file initializers must agree.

import Core library "io";

class Source { var n: i32; }

impl Source as Core.ImplicitAs(i32) {
  fn Convert(self) -> i32 { return self.n; }
}

fn Write(ref s: Source) -> i32 {
  s.n = 8;
  return 4;
}

var input: Source = {.n = 3};
var pair: {.b: i32, .a: i32} = {.a = input, .b = Write(ref input)};

fn Run() -> i32 {
  var x: Source = {.n = 3};
  var p: {.b: i32, .a: i32} = {.a = x, .b = Write(ref x)};
  Core.Print(10 * p.a + p.b);
  Core.Print(x.n);
  Core.Print(10 * pair.a + pair.b);
  Core.Print(input.n);
  return 0;
}
