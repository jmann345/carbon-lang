// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   new1 new2 new3 new4 end2 end1 move3 move4 end0 end0 live2
//   new5 end3 move5 end0 live2
//   end4 end5 live0
//
// The generic is in a library that doesn't know C++, and the class with the C++
// object is in another one. Only this file has their specifics.

import library "owner";
import library "replace";
import Cpp inline '''c++
#ifndef OBJECT_H_
#define OBJECT_H_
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
#endif
''';

fn Replace() {
  var a: array(Owner, 2) = (MakeOwner(1), MakeOwner(2));
  SetArray(ref a, 3);
  Cpp.Line();
  SetValue(&a[0], 5);
  Cpp.Line();
}

fn Run() {
  Replace();
  Cpp.Line();
}
