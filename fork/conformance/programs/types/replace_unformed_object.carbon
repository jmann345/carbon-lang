// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Single inheritance
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   101
//   102
//   103
//   104
//   205
//   206
//   207
//   308
//   109
//   110
//   111
//   212
//   113
//   114
//   115
//   116
//   117
//   218
//
// The address of an unformed object can be given to a function that assigns the
// first value (proposal #257, "Address-of and escape"). The object then has the
// dynamic type of its declaration, although the function can't know whether the
// object is the base of another one. So does a part of an unformed object, and
// an object that `slot unsafe as B = v` builds in raw storage.

import Core library "io";

interface Source { fn Make(n: i32) -> Self; }

base class B {
  var n: i32;
  virtual fn Id(unused self) -> i32 { return 1; }
  fn SetSelf(ref self, n: i32) { self = {.n = n}; }
  impl as Core.UnformedInit {}
  impl as Source { fn Make(n: i32) -> Self { return {.n = n}; } }
}
base class Middle {
  extend base: B;
  var k: i32;
  override fn Id(unused self) -> i32 { return 2; }
  impl as Core.UnformedInit {}
}
class Last {
  extend base: Middle;
  override fn Id(unused self) -> i32 { return 3; }
  impl as Core.UnformedInit {}
}
class Holder {
  var s: {.a: i32, .b: B};
  var t: (i32, B);
  var e: array(B, 2);
  var m: Middle;
  impl as Core.UnformedInit {}
}
class Adapter {
  adapt B;
  impl as Core.UnformedInit {}
}

fn Show(p: B*) { Core.Print(p->Id() * 100 + p->n); }

fn Init(p: B*, n: i32) { *p = {.n = n}; }
fn InitRef(ref b: B, n: i32) { b = {.n = n}; }
fn InitGeneric[T: Source & Core.Movable](p: T*, n: i32) { *p = T.Make(n); }
fn InitMiddle(p: Middle*, n: i32) { *p = {.base = {.n = n}, .k = 0}; }
fn InitLast(p: Last*, n: i32) {
  *p = {.base = {.base = {.n = n}, .k = 0}};
}
fn InitIf(p: B*, n: i32, now: bool) {
  if (now) { Init(p, n); }
}

fn Variables() {
  var a: B;
  Init(&a, 1);
  Show(&a);
  var b: B;
  InitRef(ref b, 2);
  Show(&b);
  var c: B;
  c.SetSelf(3);
  Show(&c);
  var d: B;
  InitGeneric(&d, 4);
  Show(&d);
}

fn DerivedVariables() {
  var a: Middle;
  InitMiddle(&a, 5);
  Show(&a);
  // The base part first, and then the other field.
  var b: Middle;
  Init(&b, 6);
  b.k = 0;
  Show(&b);
  var c: Middle;
  c = {.base = {.n = 7}, .k = 0};
  Show(&c);
  var d: Last;
  InitLast(&d, 8);
  Show(&d);
}

fn Parts() {
  var h: Holder;
  Init(&h.s.b, 9);
  Show(&h.s.b);
  Init(&h.t.1, 10);
  Show(&h.t.1);
  Init(&h.e[1], 11);
  Show(&h.e[1]);
  InitMiddle(&h.m, 12);
  Show(&h.m);
  var e: array(B, 3);
  Init(&e[2], 13);
  Show(&e[2]);
  var a: Adapter;
  Init(&a unsafe as B*, 14);
  Show(&a unsafe as B*);
}

fn Branches(first: bool) {
  var b: B;
  InitIf(&b, 15, first);
  if (not first) { b = {.n = 16}; }
  Show(&b);
}

fn Returned() -> B {
  returned var b: B;
  Init(&b, 17);
  return var;
}

fn Raw() {
  var slot: Core.MaybeUnformed(Middle);
  slot unsafe as Middle = {.base = {.n = 18}, .k = 0};
  Show(&slot unsafe as Middle*);
}

fn Run() {
  Variables();
  DerivedVariables();
  Parts();
  Branches(true);
  Branches(false);
  var r: B = Returned();
  Show(&r);
  Raw();
}
