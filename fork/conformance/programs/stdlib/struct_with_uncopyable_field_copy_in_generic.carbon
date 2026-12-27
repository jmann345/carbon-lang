// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   777
//   101
//
// A struct type with a field that can't be copied is copied by an `impl` of
// `Core.Copy` for the struct type, also in a generic function whose struct
// type names a parameter (docs/design/generics/details.md, "Lookup resolution
// and specialization").

import Core library "io";

class NoCopy {
  var n: i32;
}

impl forall [T: Core.Copy] {.a: T, .g: NoCopy} as Core.Copy {
  fn Op(self) -> {.a: T, .g: NoCopy} {
    Core.Print(777);
    return {.a = self.a, .g = {.n = self.g.n + 100}};
  }
}

fn G[T: Core.Copy & Core.Destroy](x: T) -> i32 {
  let s: {.a: T, .g: NoCopy} = {.a = x, .g = {.n = 1}};
  var t: {.a: T, .g: NoCopy} = s;
  return t.g.n;
}

fn Run() -> i32 {
  Core.Print(G(true));
  return 0;
}
