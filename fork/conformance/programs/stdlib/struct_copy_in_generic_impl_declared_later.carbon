// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   777
//   101
//
// In a generic function, a copy of a value of a struct type naming a
// parameter uses the `impl` of `Core.Copy` that matches the type of the
// specific, also when the `impl` is declared after the function
// (docs/design/generics/details.md, "Lookup resolution and specialization").

import Core library "io";

class C {
  var v: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.v = self.v + 1}; } }
}

class Tag {
  var n: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.n = self.n}; } }
}

fn G[T: Core.Copy & Core.Destroy](x: T) -> i32 {
  let s: {.a: T, .g: Tag} = {.a = x, .g = {.n = 1}};
  var t: {.a: T, .g: Tag} = s;
  return t.g.n;
}

impl forall [T: Core.Copy] {.a: T, .g: Tag} as Core.Copy {
  fn Op(self) -> {.a: T, .g: Tag} {
    Core.Print(777);
    return {.a = self.a, .g = {.n = self.g.n + 100}};
  }
}

fn Run() -> i32 {
  let c: C = {.v = 1};
  Core.Print(G(c));
  return 0;
}
