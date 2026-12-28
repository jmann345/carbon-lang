// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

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
inline Three* _Nonnull NewThree() { static Three t{{1, 2, 4}}; return &t; }
inline Position* _Nonnull NewPosition() { static Position p{9}; return &p; }
inline Raw* _Nonnull NewRaw() { static Raw r{11}; return &r; }
inline Unnamed* _Nonnull NewUnnamed() { static Unnamed u{13}; return &u; }
inline RawHolder* _Nonnull NewHolder() { static RawHolder h{NewRaw()}; return &h; }
''';

class Shapes {
  var three: Cpp.Three*;
  var position: Cpp.Position*;
  var raw: Cpp.Raw*;
  var unnamed: Cpp.Unnamed*;
  var holder: Cpp.RawHolder*;
}

fn Make() -> Shapes {
  return {.three = Cpp.NewThree(), .position = Cpp.NewPosition(),
          .raw = Cpp.NewRaw(), .unnamed = Cpp.NewUnnamed(),
          .holder = Cpp.NewHolder()};
}
