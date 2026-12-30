// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   new1 new2 new3 2000 end3 end2 end1 live0
//   new1 new2 new3 2000 new4 end2 end1 move3 move4 end0 end0 3000 end4 end3 live0
//   new11 new12 new13 new14 2000 end14 end13 live2
//   new13 new14 2000 1000 end12 end11 move13 move14 end0 end0 3000 live2
//   1000 end14 end13 live0
//
// Control leaves the right operand of an assignment before its value is
// complete (docs/design/moves.md). The parts that are complete are destroyed,
// and the old value stays alive until its scope ends. One that isn't at its own
// address prints `!`.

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

class Holder {
  var o: Cpp.Object;
  var t: (Cpp.Object, i32);
  impl as Core.DestroyImpl { fn Op(unused ref self) { Cpp.Show(1000); } }
}

fn Get(ok: bool) -> Core.Optional(i32) {
  Cpp.Show(2000);
  if (ok) { return Core.Optional(i32).Some(5); }
  return Core.Optional(i32).None();
}

fn SetTuple(ok: bool) -> Core.Optional(i32) {
  var t: (Cpp.Object, i32, Cpp.Object) =
      (Cpp.Object.Object(1), 0, Cpp.Object.Object(2));
  t = (Cpp.Object.Object(3), Get(ok)?, Cpp.Object.Object(4));
  Cpp.Show(3000);
  return Core.Optional(i32).Some(t.1);
}

fn SetClass(ok: bool, p: Holder*) -> Core.Optional(i32) {
  *p = {.o = Cpp.Object.Object(13), .t = (Cpp.Object.Object(14), Get(ok)?)};
  Cpp.Show(3000);
  return Core.Optional(i32).Some(p->t.1);
}

fn Classes() {
  var h: Holder = {.o = Cpp.Object.Object(11), .t = (Cpp.Object.Object(12), 0)};
  SetClass(false, &h);
  Cpp.Line();
  SetClass(true, &h);
  Cpp.Line();
}

fn Run() {
  SetTuple(false);
  Cpp.Line();
  SetTuple(true);
  Cpp.Line();
  Classes();
  Cpp.Line();
}
