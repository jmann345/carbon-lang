// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// KNOWN-FAIL: COMPILE-FAIL an `impl` of `Core.Copy` for a struct type is rejected, because the field-wise copy is chosen before any `impl`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   999
//   1001
//   6
//
// An `impl` of `Core.Copy` for one struct type is more specific than the
// field-wise copy of struct types, so a copy of that struct type uses it
// (docs/design/generics/details.md, "Lookup resolution and specialization").
// Another struct type with the same field type is still copied field by field
// (docs/design/classes.md, "Operations performed field-wise").

import Core library "io";

class C {
  var v: i32;
}

impl C as Core.Copy {
  fn Op(self) -> C { return {.v = self.v + 1}; }
}

impl {.c: C} as Core.Copy {
  fn Op(self) -> {.c: C} {
    Core.Print(999);
    return {.c = {.v = self.c.v + 1000}};
  }
}

fn Dup[T: Core.Copy](x: T) -> T { return x; }

fn Run() -> i32 {
  let s: {.c: C} = {.c = {.v = 1}};
  let t: {.c: C} = Dup(s);
  Core.Print(t.c.v);
  let u: {.d: C} = Dup({.d = {.v = 5}} as {.d: C});
  Core.Print(u.d.v);
  return 0;
}
