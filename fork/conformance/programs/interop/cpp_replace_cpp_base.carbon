// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   new1 new2 end1 move2 end0 tag5 tag6 live1
//   new3 end2 move3 end0 tag5 tag6 live1
//   end3 live0
//   new1 new2 new3 new4 end2 end1 move3 move4 end0 end0 tag7 live2
//   end4 end3 live0
//   end1 end2 tag2 tag8 tag9 live0
//   end2 live0
//
// A C++ base without virtual functions moves with the Carbon object that it is
// the base of (docs/design/moves.md), also if that object is the base of another
// one, and in a checked generic. The fields of the derived class, which can be
// in the tail padding of the C++ class, keep their values.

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
inline void Line() { std::printf("live%d\\n", live); }
inline void Show(int n) { std::printf("tag%d ", n); }
// Its copy constructor is trivial, but its destructor isn't.
class Padded {
 public:
  explicit Padded(int n) : n(n), c(1) {}
  Padded(const Padded& other) = default;
  ~Padded() { std::printf("end%d ", n); }
  int n;
  char c;
};
''';

base class Base { extend base: Cpp.Object; }
class Derived {
  extend base: Base;
  var x: i8;
  var y: i32;
}
fn SetBase(p: Base*, n: i32) { *p = {.base = Cpp.Object.Object(n)}; }
fn SetRef(ref b: Base, n: i32) { b = {.base = Cpp.Object.Object(n)}; }

base class Generic(T: Core.Destroy) {
  extend base: Cpp.Object;
  var v: T;
}
class Owner { var o: Cpp.Object; }
class DerivedOwner {
  extend base: Generic(Owner);
  var x: i8;
}
interface Source { fn Make(n: i32) -> Self; }
impl Owner as Source {
  fn Make(n: i32) -> Self { return {.o = Cpp.Object.Object(n)}; }
}
fn SetGeneric[T: Source & Core.Movable](p: Generic(T)*, n: i32) {
  *p = {.base = Cpp.Object.Object(n), .v = T.Make(n + 1)};
}

base class OfPadded { extend base: Cpp.Padded; }
class DerivedOfPadded {
  extend base: OfPadded;
  var x: i8;
  var y: i8;
}
fn SetPaddedTo(p: OfPadded*, n: i32) {
  *p = {.base = Cpp.Padded.Padded(n)};
}

fn InDerived() {
  var d: Derived = {.base = {.base = Cpp.Object.Object(1)}, .x = 5, .y = 6};
  SetBase(&d, 2);
  Cpp.Show(d.x as i32);
  Cpp.Show(d.y);
  Cpp.Line();
  SetRef(ref d.base, 3);
  Cpp.Show(d.x as i32);
  Cpp.Show(d.y);
  Cpp.Line();
}
fn InGeneric() {
  var d: DerivedOwner = {.base = {.base = Cpp.Object.Object(1),
                                  .v = {.o = Cpp.Object.Object(2)}},
                         .x = 7};
  SetGeneric(&d, 3);
  Cpp.Show(d.x as i32);
  Cpp.Line();
}
fn InPadding() {
  var d: DerivedOfPadded = {.base = {.base = Cpp.Padded.Padded(1)},
                            .x = 8, .y = 9};
  SetPaddedTo(&d, 2);
  Cpp.Show(d.n);
  Cpp.Show(d.x as i32);
  Cpp.Show(d.y as i32);
  Cpp.Line();
}

fn Run() {
  InDerived();
  Cpp.Line();
  InGeneric();
  Cpp.Line();
  InPadding();
  Cpp.Line();
}
