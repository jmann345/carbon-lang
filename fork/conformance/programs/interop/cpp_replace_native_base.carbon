// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH a class with a C++ base that copying its bytes does not move is still assigned over the old value, which is not destroyed
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   new1 new2 new3 new4 end2 end1 move3 move4 end0 end0 live2
//   end4 end3 live0
//
// The C++ base of a Carbon class moves before the fields, if the object that is
// assigned to is complete (docs/design/moves.md). `Derived` is final, so each
// object of it is.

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
inline void Line() { std::printf("live%d\\n", live); }
''';

class Derived {
  extend base: Cpp.Object;
  var o: Cpp.Object;
}

fn Replace() {
  var d: Derived = {.base = Cpp.Object.Object(1), .o = Cpp.Object.Object(2)};
  d = {.base = Cpp.Object.Object(3), .o = Cpp.Object.Object(4)};
  Cpp.Line();
}

fn Run() {
  Replace();
  Cpp.Line();
}
