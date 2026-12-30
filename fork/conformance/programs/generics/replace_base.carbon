// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   104
//   -1
//   104
//   5
//   3
//   204
//   -104
//   204
//   5
//   3
//   107
//   -6
//   107
//   9
//   8
//   110
//   -107
//   110
//   9
//   8
//   113
//   -11
//   113
//   9
//   12
//   50
//   -13
//   -113
//   -10
//   -7
//   -110
//   -4
//   1000
//   -204
//
// A checked generic replaces the base part of a derived object through a pointer
// to the base. That destroys the old base part once, without the destructor of
// the derived class, and leaves alone the derived class's field in the tail
// padding of the base. An object prints minus its number when it is destroyed, a
// copy prints its own number, which is 100 more, and `Derived` prints 1000.

import Core library "io";

class Small {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(self.n + 100);
      return {.n = self.n + 100};
    }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}
class Large {
  var n: i32;
  var m: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(self.n + 100);
      return {.n = self.n + 100, .m = self.m};
    }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}

base class Base {
  var v: Large;
  var k: i8;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.v = self.v, .k = self.k}; }
  }
}
class Derived {
  extend base: Base;
  var c: i8;
  impl as Core.DestroyImpl { fn Op(unused ref self) { Core.Print(1000); } }
}

base class Node(T: Core.Copy & Core.Destroy) {
  var v: T;
  var k: i8;
}
class DerivedNode(T: Core.Copy & Core.Destroy) {
  extend base: Node(T);
  var c: i8;
}

fn Replace[T: Core.Copy & Core.Movable](dst: T*, src: T*) { *dst = *src; }

fn Put[T: Core.Copy & Core.Movable](dst: Node(T)*, v: T) {
  *dst = {.v = v, .k = 9};
}

fn PrintDerived(p: Derived*) {
  Core.Print(p->v.n);
  Core.Print(p->k as i32);
  Core.Print(p->c as i32);
}

fn Run() {
  var d: Derived = {.base = {.v = {.n = 1, .m = 0}, .k = 2}, .c = 3};
  var b: Base = {.v = {.n = 4, .m = 0}, .k = 5};
  let p: Base* = &d;
  Replace(p, &b);
  PrintDerived(&d);
  Replace(p, p);
  PrintDerived(&d);

  var n: DerivedNode(Small) = {.base = {.v = {.n = 6}, .k = 0}, .c = 8};
  var v: Small = {.n = 7};
  var w: Small = {.n = 10};
  Put(&n.base, v);
  Core.Print(n.v.n);
  Core.Print(n.k as i32);
  Core.Print(n.c as i32);
  Put(&n.base, w);
  Core.Print(n.v.n);
  Core.Print(n.k as i32);
  Core.Print(n.c as i32);

  var m: DerivedNode(Large) = {.base = {.v = {.n = 11, .m = 0}, .k = 0}, .c = 12};
  var x: Large = {.n = 13, .m = 0};
  Put(&m.base, x);
  Core.Print(m.v.n);
  Core.Print(m.k as i32);
  Core.Print(m.c as i32);
  Core.Print(50);
}
