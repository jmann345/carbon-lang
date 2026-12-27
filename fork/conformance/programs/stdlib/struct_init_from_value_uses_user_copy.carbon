// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// KNOWN-FAIL: OUTPUT-MISMATCH initializing a struct variable from a struct value copies it field by field and skips the struct type's own `impl` of `Core.Copy`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   999
//   1001
//
// Initializing a variable from a value copies the value with its type's
// `Core.Copy`. A struct type with its own `impl` of `Core.Copy` is copied by
// that impl (docs/design/generics/details.md, "Lookup resolution and
// specialization").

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

fn Run() -> i32 {
  let s: {.c: C} = {.c = {.v = 1}};
  var t: {.c: C} = s;
  Core.Print(t.c.v);
  return 0;
}
