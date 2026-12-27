// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   111
//   107
//   6
//   1
//   111
//   7
//   8
//
// `const` objects of classes with virtual functions dispatch like any other
// object: the vtable pointer two bases down, in a generic class, in a
// `const` result that initializes a variable, and in `const` fields and
// elements of a class, a tuple and an array.

import Core library "io";

base class A {
  var a: i32;
  virtual fn F(self) -> i32 { return self.a; }
}
base class B {
  extend base: A;
  var b: i32;
  override fn F(self) -> i32 { return self.a + self.b; }
}
class C {
  extend base: B;
  var c: i32;
  override fn F(self) -> i32 { return self.a + self.b + self.c; }
}
class G(T: type) {
  extend base: A;
  var t: T;
  override fn F(self) -> i32 { return 100 + self.a; }
}

class Outer {
  var x: const A;
  var y: const C;
}

fn MakeConstC() -> const C {
  return {.base = {.base = {.a = 1}, .b = 2}, .c = 3};
}

fn Run() -> i32 {
  var a: const A = {.a = 5};
  var c: const C = {.base = {.base = {.a = 1}, .b = 10}, .c = 100};
  let pc: const A* = &c;
  var g: const G(i32) = {.base = {.a = 7}, .t = 0};
  let pg: const A* = &g;
  var m: C = MakeConstC();
  let pm: A* = &m;
  Core.Print(a.F());
  Core.Print(pc->F());
  Core.Print(pg->F());
  Core.Print(pm->F());
  var o: Outer = {.x = {.a = 1},
                  .y = {.base = {.base = {.a = 1}, .b = 10}, .c = 100}};
  let py: const A* = &o.y;
  Core.Print(o.x.F());
  Core.Print(py->F());
  var t: (const B, i32) = ({.base = {.a = 3}, .b = 4}, 0);
  let pt: const A* = &t.0;
  Core.Print(pt->F());
  var arr: array(const B, 2) = ({.base = {.a = 1}, .b = 1},
                                {.base = {.a = 5}, .b = 3});
  let pa: const A* = &arr[1];
  Core.Print(pa->F());
  return 0;
}
