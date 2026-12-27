// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// EXPECT-EXIT: 3
// EXPECT-STDOUT:
//   999
//   1001
//   888
//   1001
//
// A struct is copied field by field, each field by its own type's copy
// (docs/design/classes.md, "Operations performed field-wise"). When a field's
// type is a struct or tuple type with its own `impl` of `Core.Copy`, that impl
// copies the field.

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

impl (C,) as Core.Copy {
  fn Op(self) -> (C,) {
    Core.Print(888);
    return ({.v = self.0.v + 1000},);
  }
}

fn Dup[T: Core.Copy](x: T) -> T { return x; }

fn Run() -> i32 {
  let s: {.c: C} = {.c = {.v = 1}};
  let o: {.o: {.c: C}, .k: i32} = {.o = s, .k = 3};
  let t: {.o: {.c: C}, .k: i32} = Dup(o);
  Core.Print(t.o.c.v);
  let u: {.t: (C,)} = {.t = ({.v = 1},)};
  let w: {.t: (C,)} = Dup(u);
  Core.Print(w.t.0.v);
  return t.k;
}
