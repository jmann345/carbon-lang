// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   110
//   20
//   3
//   2
//   11
//   1
//   15
//   9
//   1

// A checked generic replaces an object with a proof for its own type: a base
// keeps the fields of the enclosing object in its tail padding, and a box takes a
// polymorphic member although no proof exists for that type by itself.

import Core library "io";

base class Base {
  var a: i32;
  var b: i8;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.a = self.a + 100, .b = self.b}; }
  }
}
class Derived { extend base: Base; var c: i8; }

base class Dynamic {
  var x: i32;
  virtual fn Id(unused self) -> i32 { return 1; }
  impl as Core.Copy { fn Op(self) -> Self { return {.x = self.x}; } }
}
class Final {
  extend base: Dynamic;
  var y: i32;
  override fn Id(unused self) -> i32 { return 2; }
  impl as Core.Copy {
    fn Op(self) -> Self { return {.base = {.x = self.x}, .y = self.y}; }
  }
}
class Holder {
  var v: Dynamic;
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.v = {.x = self.v.x}, .n = self.n}; }
  }
}
class Box(T: Core.Destroy) { var v: T; }

fn Replace[T: Core.Copy & Core.Movable](p: T*, src: T) { *p = src; }
fn Put[T: (Core.Copy & Core.Destroy) where Box(.Self) impls Core.Movable](
    ref b: Box(T), v: T) { b = {.v = v}; }

fn Run() {
  var d: Derived = {.base = {.a = 1, .b = 2}, .c = 3};
  var b: Base = {.a = 10, .b = 20};
  Replace(&d.base, b);
  Core.Print(d.a);
  Core.Print(d.b as i32);
  Core.Print(d.c as i32);

  var f: Final = {.base = {.x = 1}, .y = 2};
  var g: Final = {.base = {.x = 5}, .y = 6};
  Replace(&f, g);
  let p: Dynamic* = &f;
  Core.Print(p->Id());
  Core.Print(f.x + f.y);

  var h: Holder = {.v = {.x = 1}, .n = 2};
  var i: Holder = {.v = {.x = 7}, .n = 8};
  Replace(&h, i);
  Core.Print(h.v.Id());
  Core.Print(h.v.x + h.n);

  var box: Box(Dynamic) = {.v = {.x = 4}};
  var v: Dynamic = {.x = 9};
  Put(ref box, v);
  Core.Print(box.v.x);
  Core.Print(box.v.Id());
}
