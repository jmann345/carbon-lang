// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   new1 new2 new3 new4 new5 new6 new7 new8 end4 end3 end2 end1 move5 move6 move7 move8 end0 end0 end0 end0 live4
//   end8 end7 end6 end5 live0
//   new1 new2 new3 new5 new6 new7 end3 end2 end1 move5 move6 move7 end0 end0 end0 8 live3
//   end7 end6 end5 live0
//   new1 new2 new3 new4 new5 new6 end3 end2 end1 move4 move5 move6 end0 end0 end0 live3
//   end6 end5 end4 live0
//   new1 new2 new3 new4 102 end2 101 end1 move3 move4 end0 end0 live2
//   104 end4 103 end3 live0
//   live0
//   live0
//   new1 new2 copy2 copy1 end2 end1 move2 move1 end0 end0 live2
//   end1 end2 live0
//   new1 new2 new3 new4 end2 end1 move3 move4 end0 end0 2 2 live2
//   end4 end3 live0
//   new1 new2 live2
//   new3 new4 end2 end1 move3 move4 end0 end0 live2
//   end4 end3 live0
//   new1 new2 new3 new4 end2 end1 move3 move4 end0 end0 live2
//   end4 end3 live0
//
// An array of C++ objects as a part of another object, and an array of objects
// with C++ parts (docs/design/moves.md). The parts move in order, the elements
// by their index, and the objects that were moved from are destroyed in the
// reverse order. No Carbon destructor runs for these. An object that isn't at its
// own address prints `!`.

import Core library "io";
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

fn Nested() {
  var a: array(array(Cpp.Object, 2), 2) =
      ((Cpp.Object.Object(1), Cpp.Object.Object(2)),
       (Cpp.Object.Object(3), Cpp.Object.Object(4)));
  a = ((Cpp.Object.Object(5), Cpp.Object.Object(6)),
       (Cpp.Object.Object(7), Cpp.Object.Object(8)));
  Cpp.Line();
}

class Row {
  var first: Cpp.Object;
  var items: array(Cpp.Object, 2);
  var n: i32;
}
fn InClass() {
  var r: Row = {.first = Cpp.Object.Object(1),
                .items = (Cpp.Object.Object(2), Cpp.Object.Object(3)),
                .n = 4};
  r = {.first = Cpp.Object.Object(5),
       .items = (Cpp.Object.Object(6), Cpp.Object.Object(7)),
       .n = 8};
  Cpp.Show(r.n);
  Cpp.Line();
}

fn InTuple() {
  var t: (array(Cpp.Object, 2), Cpp.Object) =
      ((Cpp.Object.Object(1), Cpp.Object.Object(2)), Cpp.Object.Object(3));
  t = ((Cpp.Object.Object(4), Cpp.Object.Object(5)), Cpp.Object.Object(6));
  Cpp.Line();
}

class Named {
  var n: i32;
  var o: Cpp.Object;
  impl as Core.DestroyImpl { fn Op(ref self) { Cpp.Show(self.n + 100); } }
}
fn OfClass() {
  var a: array(Named, 2) = ({.n = 1, .o = Cpp.Object.Object(1)},
                            {.n = 2, .o = Cpp.Object.Object(2)});
  a = ({.n = 3, .o = Cpp.Object.Object(3)},
       {.n = 4, .o = Cpp.Object.Object(4)});
  Cpp.Line();
}

fn Empty() {
  var a: array(Cpp.Object, 0) = ();
  a = ();
  Cpp.Line();
}

fn FromOwnElements() {
  var a: array(Cpp.Object, 2) = (Cpp.Object.Object(1), Cpp.Object.Object(2));
  a = (a[1], a[0]);
  Cpp.Line();
}

base class Base {
  var o: Cpp.Object;
  virtual fn Id(unused self) -> i32 { return 1; }
}
class Derived {
  extend base: Base;
  override fn Id(unused self) -> i32 { return 2; }
}
fn CallId(p: Base*) -> i32 { return p->Id(); }
fn Dispatch() {
  var a: array(Derived, 2) = ({.base = {.o = Cpp.Object.Object(1)}},
                              {.base = {.o = Cpp.Object.Object(2)}});
  a = ({.base = {.o = Cpp.Object.Object(3)}},
       {.base = {.o = Cpp.Object.Object(4)}});
  Cpp.Show(CallId(&a[0]));
  Cpp.Show(CallId(&a[1]));
  Cpp.Line();
}

class Pack { adapt array(Cpp.Object, 2); }
fn MakeItems(n: i32) -> array(Cpp.Object, 2) {
  return (Cpp.Object.Object(n), Cpp.Object.Object(n + 1));
}
fn MakePack(n: i32) -> Pack { return MakeItems(n) as Pack; }
fn Adapter() {
  var a: Pack = MakePack(1);
  Cpp.Line();
  a = MakePack(3);
  Cpp.Line();
}

fn ConstElements() {
  var a: array(const Cpp.Object, 2) =
      (Cpp.Object.Object(1), Cpp.Object.Object(2));
  a = (Cpp.Object.Object(3), Cpp.Object.Object(4));
  Cpp.Line();
}

fn Run() {
  Nested();
  Cpp.Line();
  InClass();
  Cpp.Line();
  InTuple();
  Cpp.Line();
  OfClass();
  Cpp.Line();
  Empty();
  Cpp.Line();
  FromOwnElements();
  Cpp.Line();
  Dispatch();
  Cpp.Line();
  Adapter();
  Cpp.Line();
  ConstElements();
  Cpp.Line();
}
