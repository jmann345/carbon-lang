// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   new1 new2 end1 move2 end0 tag2 live1
//   end2 live0
//   new3 new4 end3 move4 end0 tag4 tag5 live1
//   end4 live0
//   new5 new6 end5 move6 end0 live1
//   end6 live0
//
// An abstract base without virtual functions moves with the object that it is a
// part of (docs/design/moves.md), field by field.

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

abstract class Tagged { var tag: i32; }
abstract class Named {
  extend base: Tagged;
  var name: i32;
}
abstract class Empty {}

class OfTagged {
  extend base: Tagged;
  var o: Cpp.Object;
}
class OfNamed {
  extend base: Named;
  var o: Cpp.Object;
}
class OfEmpty {
  extend base: Empty;
  var o: Cpp.Object;
}

fn ReplaceTagged() {
  var a: OfTagged = {.base = {.tag = 1}, .o = Cpp.Object.Object(1)};
  a = {.base = {.tag = 2}, .o = Cpp.Object.Object(2)};
  Cpp.Show(a.tag);
  Cpp.Line();
}

fn ReplaceNamed() {
  var a: OfNamed = {.base = {.base = {.tag = 2}, .name = 3},
                    .o = Cpp.Object.Object(3)};
  a = {.base = {.base = {.tag = 4}, .name = 5}, .o = Cpp.Object.Object(4)};
  Cpp.Show(a.tag);
  Cpp.Show(a.name);
  Cpp.Line();
}

fn ReplaceEmpty() {
  var a: OfEmpty = {.base = {}, .o = Cpp.Object.Object(5)};
  a = {.base = {}, .o = Cpp.Object.Object(6)};
  Cpp.Line();
}

fn Run() {
  ReplaceTagged();
  Cpp.Line();
  ReplaceNamed();
  Cpp.Line();
  ReplaceEmpty();
  Cpp.Line();
}
