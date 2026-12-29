// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   5
//
// A checked caller receives a new object through an interface that declares
// one. The implementation returns a value, which the call copies into the new
// object (docs/design/generics/details.md, "`impl` members vs `interface`
// members").

import Core library "io";

interface Make { fn Get(self) -> {.a: i32, .b: i32}; }

impl {.a: i32, .b: i32} as Make {
  fn Get(self) -> val {.a: i32, .b: i32} { return self; }
}

fn ReadB[T: Make](x: T) -> i32 { return x.(Make.Get)().b; }

fn Run() {
  let p: {.a: i32, .b: i32} = {.a = 5, .b = 6};
  Core.Print(ReadB(p));
  Core.Print(p.(Make.Get)().a);
}
