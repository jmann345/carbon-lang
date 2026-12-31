// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   new1 live1
//   new3 end1 move3 end0 live1
//   end3 live0
//   new1 live1
//   new3 end1 move3 end0 live1
//   end3 live0
//   new1 live1
//   new3 end1 move3 end0 live1
//   end3 live0
//   new1 new2 live2
//   new3 new4 end2 end1 move3 move4 end0 end0 live2
//   end4 end3 live0
//   new1 new2 live2
//   new3 new4 end2 end1 move3 move4 end0 end0 live2
//   end4 end3 live0
//   new1 new2 new3 new4 live4
//   new5 new6 new7 new8 end4 end3 end2 end1 move5 move6 move7 move8 end0 end0 end0 end0 live4
//   end8 end7 end6 end5 live0
//   new1 new2 live2
//   new3 new4 end2 end1 move3 move4 end0 end0 live2
//   end4 end3 live0
//   new1 new2 live2
//   new3 end1 move3 end0 2 7 live2
//   end2 end3 live0
//   new1 live1
//   new3 end1 move3 end0 2 7 live1
//   end3 live0
//
// A checked generic with `T: Core.Movable` replaces objects whose C++ parts a
// constructor has to move (docs/design/moves.md): a `T`, and an object of each
// kind that holds a `T`. The new value is complete before the old one is
// destroyed. Then the parts move in order, and those that were moved from are
// destroyed in the reverse order. A base keeps the dynamic type and the other
// fields of its object. A C++ object that isn't at its own address prints `!`.

import Cpp inline '''c++
#include <cstdio>

inline int live = 0;
// Knows its number and its address, and prints what happens to it.
struct Object {
  int n;
  const Object* self = this;
  explicit Object(int n) : n(n) { Print("new"); ++live; }
  Object(const Object& other) : n(other.n) { other.Print("copy"); ++live; }
  Object(Object&& other) : n(other.n) {
    other.Print("move");
    other.n = 0;
    ++live;
  }
  ~Object() { Print("end"); --live; }
  void Print(const char* what) const {
    std::printf("%s%d%s ", what, n, self == this ? "" : "!");
  }
};
inline void Show(int n) { std::printf("%d ", n); }
inline void Line() { std::printf("live%d\\n", live); }
''';

interface Source { fn Make(n: i32) -> Self; }

class Owner {
  var o: Cpp.Object;
  impl as Source {
    fn Make(n: i32) -> Self { return {.o = Cpp.Object.Object(n)}; }
  }
}

class Box(T: Core.Destroy) { var v: T; }
class Wrap(T: Core.Destroy) { adapt T; }
base class First { var o: Cpp.Object; }
class Second(T: Core.Destroy) {
  extend base: First;
  var v: T;
}

fn SetValue[T: Source & Core.Movable](p: T*, n: i32) { *p = T.Make(n); }
fn SetBox[T: Source & Core.Movable](ref b: Box(T), n: i32) {
  b = {.v = T.Make(n)};
}
fn SetWrap[T: Source & Core.Movable](ref w: Wrap(T), n: i32) {
  w = T.Make(n) as Wrap(T);
}
fn SetTuple[T: Source & Core.Movable](ref t: (T, T), n: i32) {
  t = (T.Make(n), T.Make(n + 1));
}
fn SetArray[T: Source & Core.Movable](ref a: array(T, 2), n: i32) {
  a = (T.Make(n), T.Make(n + 1));
}
fn SetNested[T: Source & Core.Movable](ref a: array(array(T, 2), 2), n: i32) {
  a = ((T.Make(n), T.Make(n + 1)), (T.Make(n + 2), T.Make(n + 3)));
}
fn SetSecond[T: Source & Core.Movable](ref s: Second(T), n: i32) {
  s = {.base = {.o = Cpp.Object.Object(n)}, .v = T.Make(n + 1)};
}

fn MakeOwner(n: i32) -> Owner { return {.o = Cpp.Object.Object(n)}; }

fn Value() {
  var a: Owner = MakeOwner(1);
  Cpp.Line();
  SetValue(&a, 3);
  Cpp.Line();
}
fn InBox() {
  var a: Box(Owner) = {.v = MakeOwner(1)};
  Cpp.Line();
  SetBox(ref a, 3);
  Cpp.Line();
}
fn InWrap() {
  var a: Wrap(Owner) = MakeOwner(1) as Wrap(Owner);
  Cpp.Line();
  SetWrap(ref a, 3);
  Cpp.Line();
}
fn InTuple() {
  var a: (Owner, Owner) = (MakeOwner(1), MakeOwner(2));
  Cpp.Line();
  SetTuple(ref a, 3);
  Cpp.Line();
}
fn InArray() {
  var a: array(Owner, 2) = (MakeOwner(1), MakeOwner(2));
  Cpp.Line();
  SetArray(ref a, 3);
  Cpp.Line();
}
fn InNestedArray() {
  var a: array(array(Owner, 2), 2) =
      ((MakeOwner(1), MakeOwner(2)), (MakeOwner(3), MakeOwner(4)));
  Cpp.Line();
  SetNested(ref a, 5);
  Cpp.Line();
}
fn BesideBase() {
  var a: Second(Owner) = {.base = {.o = Cpp.Object.Object(1)},
                          .v = MakeOwner(2)};
  Cpp.Line();
  SetSecond(ref a, 3);
  Cpp.Line();
}

base class Shape {
  var o: Cpp.Object;
  virtual fn Id(unused self) -> i32 { return 1; }
  impl as Source {
    fn Make(n: i32) -> Self { return {.o = Cpp.Object.Object(n)}; }
  }
}
class Circle {
  extend base: Shape;
  var p: Cpp.Object;
  var k: i32;
  override fn Id(unused self) -> i32 { return 2; }
}
fn CallId(p: Shape*) -> i32 { return p->Id(); }
fn OfBase() {
  var c: Circle = {.base = {.o = Cpp.Object.Object(1)},
                   .p = Cpp.Object.Object(2),
                   .k = 7};
  Cpp.Line();
  let p: Shape* = &c;
  SetValue(p, 3);
  Cpp.Show(CallId(p));
  Cpp.Show(c.k);
  Cpp.Line();
}

base class DynamicBox(T: Core.Destroy) {
  var v: T;
  virtual fn Id(unused self) -> i32 { return 1; }
}
class Derived {
  extend base: DynamicBox(Owner);
  var k: i32;
  override fn Id(unused self) -> i32 { return 2; }
}
fn SetDynamicBox[T: Source & Core.Movable](p: DynamicBox(T)*, n: i32) {
  *p = {.v = T.Make(n)};
}
fn CallBoxId(p: DynamicBox(Owner)*) -> i32 { return p->Id(); }
fn OfDependentBase() {
  var d: Derived = {.base = {.v = MakeOwner(1)}, .k = 7};
  Cpp.Line();
  let p: DynamicBox(Owner)* = &d;
  SetDynamicBox(p, 3);
  Cpp.Show(CallBoxId(p));
  Cpp.Show(d.k);
  Cpp.Line();
}

fn Run() {
  Value();
  Cpp.Line();
  InBox();
  Cpp.Line();
  InWrap();
  Cpp.Line();
  InTuple();
  Cpp.Line();
  InArray();
  Cpp.Line();
  InNestedArray();
  Cpp.Line();
  BesideBase();
  Cpp.Line();
  OfBase();
  Cpp.Line();
  OfDependentBase();
  Cpp.Line();
}
