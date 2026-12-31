// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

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

class Owner {
  var o: Cpp.Object;
  impl as Source {
    fn Make(n: i32) -> Self { return {.o = Cpp.Object.Object(n)}; }
  }
}

fn MakeOwner(n: i32) -> Owner { return {.o = Cpp.Object.Object(n)}; }
