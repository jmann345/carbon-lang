// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// EXPECT-EXIT: 102
// EXPECT-STDOUT:
//   7
//   107
//   4
//   101
//   101
//
// A struct type is copied field by field, each field by its own type's
// `Core.Copy` impl, so it satisfies `Core.Copy` when every field type does
// (docs/design/classes.md, "Operations performed field-wise"). This holds for
// a struct type that names a generic parameter, and for nested struct types.

import Core library "io";

class C {
  var v: i32;
}

impl C as Core.Copy {
  fn Op(self) -> C {
    Core.Print(self.v);
    return {.v = self.v + 100};
  }
}

fn Dup[T: Core.Copy](x: T) -> T { return x; }

fn Wrap[T: Core.Copy](x: T) -> {.a: T, .n: {.b: T, .k: i32}} {
  let s: {.a: T, .n: {.b: T, .k: i32}} = {.a = x, .n = {.b = x, .k = 5}};
  return Dup(s);
}

class Quiet {
  var v: i32;
}

impl Quiet as Core.Copy {
  fn Op(self) -> Quiet { return {.v = self.v + 100}; }
}

fn Run() -> i32 {
  // The `C` field is copied through its own impl, which prints `7`.
  let s: {.a: i32, .c: C, .b: bool} = {.a = 3, .c = {.v = 7}, .b = true};
  let t: {.a: i32, .c: C, .b: bool} = Dup(s);
  Core.Print(t.c.v);

  // A struct too large to return in registers.
  let big: {.p: i64, .q: i64, .r: i64, .s: i64} =
      {.p = 1, .q = 2, .r = 3, .s = 4};
  let big2: {.p: i64, .q: i64, .r: i64, .s: i64} = Dup(big);
  Core.Print(big2.s as i32);

  let w: {.a: Quiet, .n: {.b: Quiet, .k: i32}} = Wrap({.v = 1} as Quiet);
  Core.Print(w.a.v);
  Core.Print(w.n.b.v);

  let empty: {} = Dup({});
  return t.a + w.n.k * 10 + (if t.b then 49 else 0);
}
