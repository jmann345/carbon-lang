// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   new1 new2 end1 move2 end0 tag42 tag43 live1
//   end2 live0
//   new3 new4 new5 new6 end4 end3 move5 move6 end0 end0 tag44 tag45 tag5 live2
//   end6 end5 live0
//
// Replacing the base part of an object through a pointer moves only the data of
// the base (docs/design/moves.md). The fields of the derived class, which can
// be in the bytes after the last field of the base, keep their values.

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
inline void Show(int n) { std::printf("tag%d ", n); }
inline void Line() { std::printf("live%d\\n", live); }
''';

base class Base {
  var o: Cpp.Object;
  var pair: (i64, i8);
}
class Derived {
  extend base: Base;
  var x: i8;
  var y: i8;
}
base class Middle {
  extend base: Base;
  var second: Cpp.Object;
  var last: {.a: i64, .b: i8};
}
class Lowest {
  extend base: Middle;
  var x: i8;
  var y: i16;
}

fn SetBase(p: Base*, n: i32) {
  *p = {.o = Cpp.Object.Object(n), .pair = (n as i64, 1)};
}

fn SetMiddle(p: Middle*, n: i32) {
  *p = {.base = {.o = Cpp.Object.Object(n), .pair = (0, 1)},
        .second = Cpp.Object.Object(n + 1),
        .last = {.a = 0, .b = 5}};
}

fn ReplaceBase() {
  var d: Derived = {.base = {.o = Cpp.Object.Object(1), .pair = (1, 2)},
                    .x = 42, .y = 43};
  SetBase(&d, 2);
  Cpp.Show(d.x as i32);
  Cpp.Show(d.y as i32);
  Cpp.Line();
}

fn ReplaceMiddle() {
  var d: Lowest = {
      .base = {.base = {.o = Cpp.Object.Object(3), .pair = (1, 2)},
               .second = Cpp.Object.Object(4),
               .last = {.a = 1, .b = 2}},
      .x = 44, .y = 45};
  SetMiddle(&d, 5);
  Cpp.Show(d.x as i32);
  Cpp.Show(d.y as i32);
  Cpp.Show(d.last.b as i32);
  Cpp.Line();
}

fn Run() {
  ReplaceBase();
  Cpp.Line();
  ReplaceMiddle();
  Cpp.Line();
}
