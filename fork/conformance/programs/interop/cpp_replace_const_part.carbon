// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   new1 new2 end1 move2 end0 tag2 live1
//   end2 live0
//
// A `const` part of an object moves as one without `const` does
// (docs/design/moves.md).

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

fn Replace() {
  var t: (const Cpp.Object, i32) = (Cpp.Object.Object(1), 1);
  t = (Cpp.Object.Object(2), 2);
  Cpp.Show(t.1);
  Cpp.Line();
}

fn Run() {
  Replace();
  Cpp.Line();
}
