// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   999
//   1001
//   999
//   2001
//   999
//   1001
//   999
//   1001
//   888
//   1001
//   5
//   2
//
// A struct or tuple type with its own `impl` of `Core.Copy` is copied by that
// impl wherever a value of the type is copied: a variable that starts from a
// value or from another variable, a returned parameter, and a field of a
// struct (docs/design/generics/details.md, "Lookup resolution and
// specialization"). A literal makes a new value and copies nothing, and a
// struct type without its own impl is still copied field by field.

import Core library "io";
class C { var v: i32; }
impl C as Core.Copy { fn Op(self) -> C { return {.v = self.v + 1}; } }
impl {.c: C} as Core.Copy {
  fn Op(self) -> {.c: C} { Core.Print(999); return {.c = {.v = self.c.v + 1000}}; }
}
impl (C, i32) as Core.Copy {
  fn Op(self) -> (C, i32) { Core.Print(888); return ({.v = self.0.v + 1000}, self.1); }
}
fn Ret(s: {.c: C}) -> {.c: C} { return s; }
fn Run() -> i32 {
  let s: {.c: C} = {.c = {.v = 1}};
  var t: {.c: C} = s;        // 999, t.c.v = 1001
  Core.Print(t.c.v);
  var u: {.c: C} = t;        // from a var: 999 -> 2001
  Core.Print(u.c.v);
  let r: {.c: C} = Ret(s);   // 999 -> 1001
  Core.Print(r.c.v);
  let n: {.o: {.c: C}} = {.o = s};
  var m: {.o: {.c: C}} = n;  // nested field: 999 -> 1001
  Core.Print(m.o.c.v);
  let p: (C, i32) = ({.v = 1}, 2);
  var q: (C, i32) = p;       // 888 -> 1001
  Core.Print(q.0.v);
  var lit: {.c: C} = {.c = {.v = 5}};  // literal: no copy
  Core.Print(lit.c.v);
  let d: {.d: C} = {.d = {.v = 1}};
  var e: {.d: C} = d;        // no user impl: field-wise -> 2
  Core.Print(e.d.v);
  return 0;
}
