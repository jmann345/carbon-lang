// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   777
//   1
//   888
//   1
//   1
//   1106
//   777
//   888
//   1106
//
// In a generic function, a variable that starts from a value of a struct or
// tuple type naming a parameter is copied by the `impl` of `Core.Copy` that
// matches the type of each specific (docs/design/generics/details.md, "Lookup
// resolution and specialization"); a type that no such `impl` matches is
// copied field by field. `C` prints 1 for each copy.

import Core library "io";

class C {
  var v: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { Core.Print(1); return {.v = self.v + 1}; }
  }
}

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

impl forall [T: Core.Copy] (T, Tag) as Core.Copy {
  fn Op(self) -> (T, Tag) {
    Core.Print(888);
    return (self.0, {.n = self.1.n + 1000});
  }
}

fn G[T: Core.Copy & Core.Destroy](x: T) -> i32 {
  let s: {.a: T, .g: Tag} = {.a = x, .g = {.n = 1}};
  var t: {.a: T, .g: Tag} = s;
  let p: (T, Tag) = (x, {.n = 2});
  var q: (T, Tag) = p;
  // No `impl` matches this type, so it is copied field by field.
  let u: {.a: T, .c: Tag} = {.a = x, .c = {.n = 3}};
  var w: {.a: T, .c: Tag} = u;
  return t.g.n + q.1.n + w.c.n;
}

fn Run() -> i32 {
  let c: C = {.v = 1};
  Core.Print(G(c));
  Core.Print(G(5 as i32));
  return 0;
}
