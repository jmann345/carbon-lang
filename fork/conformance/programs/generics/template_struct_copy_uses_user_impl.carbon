// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// KNOWN-FAIL: OUTPUT-MISMATCH a template copies a value of a struct type naming its parameter field by field, and doesn't use the `impl` of `Core.Copy` that matches the type of the instantiation
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   777
//   101
//
// An instantiation of a template copies a value of a struct type with the
// most specific `impl` of `Core.Copy` for its type
// (docs/design/generics/details.md, "Lookup resolution and specialization").

import Core library "io";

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

fn CopyInTemplate[template T: type](x: T) -> i32 {
  let s: {.a: T, .g: Tag} = {.a = x, .g = {.n = 1}};
  var t: {.a: T, .g: Tag} = s;
  return t.g.n;
}

fn Run() -> i32 {
  Core.Print(CopyInTemplate(true));
  return 0;
}
