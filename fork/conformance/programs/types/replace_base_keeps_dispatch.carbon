// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Single inheritance
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -1
//   11
//   3345
//   -11
//   12
//   3345
//   -12
//   13
//   3345
//   -13
//   14
//   3345
//   -14
//   15
//   3345
//   -15
//   16
//   3845
//   -16
//   17
//   3845
//   -17
//   18
//   3845
//   -18
//   118
//   3845
//   -118
//   501
//   502
//   601
//   602
//
// Replacing the base of a derived object (docs/design/moves.md) destroys its old
// part once, which prints minus its number. The object keeps its dynamic type,
// whose `Id` is 3, and its own fields, also those in the tail padding of the
// base. `Show` prints the number of the part, and `Id` and these fields in one
// number. A variable without a value gets its dynamic type from the first
// assignment.

import Core library "io";

class Part {
  var n: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.n = self.n + 100}; } }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}

base class Base {
  var p: Part;
  var k: i8;
  virtual fn Id(unused self) -> i32 { return 1; }
  fn SetSelf(ref self, n: i32) { self = {.p = {.n = n}, .k = 7}; }
  impl as Core.Copy {
    fn Op(self) -> Self { return {.p = self.p, .k = self.k}; }
  }
}
base class Middle {
  extend base: Base;
  var m: i8;
  override fn Id(unused self) -> i32 { return 2; }
}
class Derived {
  extend base: Middle;
  var c: i8;
  var d: i8;
  override fn Id(unused self) -> i32 { return 3; }
}
class Adapter { adapt Base; }

fn CallId(p: Base*) -> i32 { return p->Id(); }
fn Show(d: Derived*) {
  Core.Print(d->p.n);
  Core.Print(CallId(d) * 1000 + (d->m as i32) * 100 + (d->c as i32) * 10 +
             (d->d as i32));
}

fn SetPointer(p: Base*, n: i32) { *p = {.p = {.n = n}, .k = 7}; }
fn SetRef(ref b: Base, n: i32) { b = {.p = {.n = n}, .k = 7}; }
fn SetAdapter(p: Base*, n: i32) {
  (*p as Adapter) = ({.p = {.n = n}, .k = 7} as Base) as Adapter;
}
fn SetMiddle(p: Middle*, n: i32) {
  *p = {.base = {.p = {.n = n}, .k = 7}, .m = 8};
}
fn SetTemplate[template T: type](p: T*, n: i32) {
  *p = {.p = {.n = n}, .k = 7};
}
fn SetToItself(p: Base*) { *p = *p; }

fn Replace() {
  var d: Derived = {.base = {.base = {.p = {.n = 1}, .k = 2}, .m = 3},
                    .c = 4, .d = 5};
  let p: Base* = &d;
  SetPointer(p, 11);
  Show(&d);
  SetRef(ref *p, 12);
  Show(&d);
  d.SetSelf(13);
  Show(&d);
  SetAdapter(p, 14);
  Show(&d);
  d.base.base = {.p = {.n = 15}, .k = 7};
  Show(&d);
  SetMiddle(&d, 16);
  Show(&d);
  d.base = {.base = {.p = {.n = 17}, .k = 7}, .m = 8};
  Show(&d);
  SetTemplate(p, 18);
  Show(&d);
  SetToItself(p);
  Show(&d);
}

base class Unformed {
  var n: i32;
  virtual fn Id(unused self) -> i32 { return 5; }
  impl as Core.UnformedInit {}
}
class DerivedUnformed {
  extend base: Unformed;
  override fn Id(unused self) -> i32 { return 6; }
  impl as Core.UnformedInit {}
}
fn ShowUnformed(p: Unformed*) { Core.Print(p->Id() * 100 + p->n); }

fn FirstAssignment() {
  var u: Unformed;
  u = {.n = 1};
  ShowUnformed(&u);
  var a: array(Unformed, 2);
  a[1] = {.n = 2};
  ShowUnformed(&a[1]);
  var d: DerivedUnformed;
  d = {.base = {.n = 1}};
  ShowUnformed(&d);
  var b: array(DerivedUnformed, 2);
  b[1] = {.base = {.n = 2}};
  ShowUnformed(&b[1]);
}

fn Run() {
  Replace();
  FirstAssignment();
}
