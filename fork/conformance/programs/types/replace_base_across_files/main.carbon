// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Single inheritance
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   2
//   3
//   3
//   2
//   3
//   4
//   2
//
// One library declares a class with virtual functions, another replaces an
// object of it through a pointer, and this file has the derived class. The
// object keeps its dynamic type and its own field, also if this file does it.

import Core library "io";
import library "shapes";
import library "set";

class Circle {
  extend base: Shape;
  var c: i8;
  override fn Id(unused self) -> i32 { return 2; }
}
class OfBox {
  extend base: Box(i32);
  override fn Id(unused self) -> i32 { return 2; }
}

fn SetHere(p: Shape*, n: i32) { *p = {.n = n, .k = 7}; }
fn BoxId(p: Box(i32)*) -> i32 { return p->Id(); }

fn Run() {
  var d: Circle = {.base = {.n = 1, .k = 0}, .c = 3};
  SetShape(&d, 2);
  Core.Print(d.n);
  Core.Print(CallId(&d));
  Core.Print(d.c as i32);
  SetHere(&d, 3);
  Core.Print(d.n);
  Core.Print(CallId(&d));
  Core.Print(d.c as i32);

  var i: i32 = 0;
  var b: OfBox = {.base = {.n = 1, .p = &i}};
  SetBox(&b, 4);
  Core.Print(b.n);
  Core.Print(BoxId(&b));
}
