// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   102
//   101
//   -2
//   -1
//   1000
//   201
//   -102
//   2000
//   -101
//   -201
//   104
//   103
//   -4
//   -3
//   1000
//   203
//   -104
//   2000
//   -103
//   -203
//   106
//   105
//   -6
//   -5
//   1000
//   206
//   205
//   -105
//   -106
//   2000
//   -205
//   -206
//   108
//   107
//   -8
//   -7
//   1000
//   208
//   207
//   -107
//   -108
//   2000
//   -207
//   -208
//   111
//   -9
//   7
//   1000
//   211
//   -111
//   8
//   2000
//   -211
//   -11
//   112
//   -10
//   7
//   1000
//   212
//   -112
//   8
//   2000
//   -212
//   -12
//   113
//   1
//   213
//   -113
//   2
//   -213
//   3
//   2000
//   -13
//   114
//   1
//   214
//   -114
//   2
//   -214
//   3
//   2000
//   -14
//
// The right operand is complete before the old value is destroyed, also if it
// reads parts of the old value or is converted to the type of the destination:
// a tuple, an array, a class and a choice of `T`. An object prints minus its
// number when it is destroyed, and a copy prints its own number, which is 100
// more. The parts of an object are destroyed in the reverse order.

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

class Box(T: Core.Copy & Core.Destroy) {
  var v: T;
  var k: i32;
}

choice Maybe(T: Core.Copy & Core.Destroy) {
  Some(v: T),
  None
}

fn Tuple[T: Core.Copy & Core.Movable](ref t: (T, T)) {
  t = (t.1, t.0);
  Core.Print(1000);
  t.0 = t.1;
  Core.Print(2000);
}

fn Array[T: Core.Copy & Core.Movable](ref a: array(T, 2)) {
  a = (a[1], a[0]);
  Core.Print(1000);
  a = (a[0], a[1]);
  Core.Print(2000);
}

fn Class[T: Core.Copy & Core.Movable](p: Box(T)*, v: T) {
  *p = {.v = v, .k = 7};
  Core.Print(p->k);
  Core.Print(1000);
  *p = {.v = p->v, .k = p->k + 1};
  Core.Print(p->k);
  Core.Print(2000);
}

fn Choice[T: Core.Copy & Core.Movable](ref c: Maybe(T), v: T) {
  c = Maybe(T).Some(v);
  Core.Print(1);
  c = c;
  Core.Print(2);
  c = Maybe(T).None;
  c = Maybe(T).None;
  Core.Print(3);
  Core.Print(2000);
}

fn SmallTuple() {
  var t: (Small, Small) = ({.n = 1}, {.n = 2});
  Tuple(ref t);
}
fn LargeTuple() {
  var t: (Large, Large) = ({.n = 3, .m = 0}, {.n = 4, .m = 0});
  Tuple(ref t);
}
fn SmallArray() {
  var a: array(Small, 2) = ({.n = 5}, {.n = 6});
  Array(ref a);
}
fn LargeArray() {
  var a: array(Large, 2) = ({.n = 7, .m = 0}, {.n = 8, .m = 0});
  Array(ref a);
}
fn SmallClass() {
  var v: Small = {.n = 11};
  var b: Box(Small) = {.v = {.n = 9}, .k = 0};
  Class(&b, v);
}
fn LargeClass() {
  var v: Large = {.n = 12, .m = 0};
  var b: Box(Large) = {.v = {.n = 10, .m = 0}, .k = 0};
  Class(&b, v);
}
fn SmallChoice() {
  var v: Small = {.n = 13};
  var c: Maybe(Small) = Maybe(Small).None;
  Choice(ref c, v);
}
fn LargeChoice() {
  var v: Large = {.n = 14, .m = 0};
  var c: Maybe(Large) = Maybe(Large).None;
  Choice(ref c, v);
}

fn Run() {
  SmallTuple();
  LargeTuple();
  SmallArray();
  LargeArray();
  SmallClass();
  LargeClass();
  SmallChoice();
  LargeChoice();
}
