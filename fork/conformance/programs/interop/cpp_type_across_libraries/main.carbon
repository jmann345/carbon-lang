// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   9
//   11
//   13
//   22
//
// Two libraries declare the same C++ types, as they do when both import a
// header. A class of one library has fields of these types, and the other one
// uses them, in Carbon and in C++.

import Core library "io";
import library "shapes";

import Cpp inline '''c++
#ifndef SHAPE_TYPES_H_
#define SHAPE_TYPES_H_
extern "C" {
struct Raw { int value; };
}
typedef struct { int value; } Unnamed;
template <class T, int N> struct Array {
  T values[N];
  struct Position { int index; };
  int Sum() const { int sum = 0; for (T v : values) sum += v; return sum; }
};
template <class T> struct Holder { T held; };
using Three = Array<int, 3>;
using Position = Three::Position;
using RawHolder = Holder<const Raw*>;
#endif
''';

inline Cpp '''
int ReadThree(Three* _Nonnull t) { return t->Sum(); }
int ReadHolder(RawHolder* _Nonnull h) { return h->held->value * 2; }
''';

fn Run() -> i32 {
  var s: Shapes = Make();
  Core.Print(Cpp.ReadThree(s.three));
  Core.Print(s.position->index);
  Core.Print(s.raw->value);
  Core.Print(s.unnamed->value);
  Core.Print(Cpp.ReadHolder(s.holder));
  return 0;
}
