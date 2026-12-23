// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   1
//   1
//   2
//   4
//   3
//   6
//   5
//   8
//   7
//   10
//   9
//
// The right-hand side of an assignment reads the old value of the variable
// (docs/design/assignment.md, "Tuples, structs, choice types, and data
// classes"), also if the variable is a tuple or struct with one element.

import Core library "io";

class C { var n: i32; var m: i32; }

class Holder(T: type) { var t: (T,); }

fn Swapped(t: (C,)*) -> (C,) { return ({.n = (*t).0.m, .m = (*t).0.n},); }

fn Run() -> i32 {
  var t: (C,) = ({.n = 1, .m = 2},);
  t = ({.n = t.0.m, .m = t.0.n},);
  Core.Print(t.0.n);
  Core.Print(t.0.m);
  t = Swapped(&t);
  Core.Print(t.0.n);
  Core.Print(t.0.m);

  var u: ((i32, i32),) = ((3, 4),);
  u = ((u.0.1, u.0.0),);
  Core.Print(u.0.0);
  Core.Print(u.0.1);

  var a: (array(i32, 2),) = ((5, 6),);
  a = ((a.0[1], a.0[0]),);
  Core.Print(a.0[0]);
  Core.Print(a.0[1]);

  var s: {.c: C} = {.c = {.n = 7, .m = 8}};
  s = {.c = {.n = s.c.m, .m = s.c.n}};
  Core.Print(s.c.n);
  Core.Print(s.c.m);

  var g: Holder(C) = {.t = ({.n = 9, .m = 10},)};
  g = {.t = ({.n = g.t.0.m, .m = g.t.0.n},)};
  Core.Print(g.t.0.n);
  Core.Print(g.t.0.m);
  return 0;
}
