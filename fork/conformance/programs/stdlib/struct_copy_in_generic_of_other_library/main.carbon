// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   777
//   777
//   201
//   777
//   777
//   201
//
// A generic function copies a value of a struct type naming its parameters
// with the `impl` of `Core.Copy` that matches the type of each specific, so
// it copies the same type the same way wherever it is declared: here in a
// library that sees no such `impl`, and in this file
// (docs/design/generics/details.md, "Lookup resolution and specialization").
// Each copy by the `impl` prints 777 and adds 100.

import Core library "io";
import library "copier";

class Tag {
  var n: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.n = self.n}; } }
}

impl forall [T: Core.Copy] {.a: T, .g: Tag} as Core.Copy {
  fn Op(self) -> {.a: T, .g: Tag} {
    Core.Print(777);
    return {.a = self.a, .g = {.n = self.g.n + 100}};
  }
}

fn LocalCopy[T: Core.Copy & Core.Destroy, U: Core.Copy & Core.Destroy](
    s: {.a: T, .g: U}) -> {.a: T, .g: U} {
  var t: {.a: T, .g: U} = s;
  return t;
}

fn Run() -> i32 {
  let s: {.a: i32, .g: Tag} = {.a = 1, .g = {.n = 1}};
  Core.Print(Copy(s).g.n);
  Core.Print(LocalCopy(s).g.n);
  return 0;
}
