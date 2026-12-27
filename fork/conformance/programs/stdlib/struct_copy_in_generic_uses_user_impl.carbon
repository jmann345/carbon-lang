// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// KNOWN-FAIL: OUTPUT-MISMATCH in a generic function, a variable that starts from a value of a struct type naming a parameter is copied field by field, also when an `impl` of `Core.Copy` matches the struct type of the specific
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   777
//   777
//   3
//
// A struct type with its own `impl` of `Core.Copy` is copied by that impl
// wherever a value of the type is copied (docs/design/generics/details.md,
// "Lookup resolution and specialization"), also inside a generic function
// whose struct type names a parameter.

import Core library "io";

class C {
  var v: i32;
}

impl C as Core.Copy {
  fn Op(self) -> C { return {.v = self.v + 1}; }
}

class Tag {}

impl Tag as Core.Copy {
  fn Op(unused self) -> Tag { return {}; }
}

impl forall [T: Core.Copy] {.a: T, .g: Tag} as Core.Copy {
  fn Op(self) -> {.a: T, .g: Tag} {
    Core.Print(777);
    return {.a = self.a, .g = {}};
  }
}

fn Dup[T: Core.Copy](x: T) -> T { return x; }

fn G[T: Core.Copy & Core.Destroy](x: T) -> {.a: T, .g: Tag} {
  let s: {.a: T, .g: Tag} = {.a = x, .g = {}};
  var t: {.a: T, .g: Tag} = s;
  return Dup(t);
}

fn Run() -> i32 {
  let c: C = {.v = 1};
  let r: {.a: C, .g: Tag} = G(c);
  Core.Print(r.a.v);
  return 0;
}
