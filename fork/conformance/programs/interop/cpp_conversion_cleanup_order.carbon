// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2143
//   2
//
// The implicit conversion of the first argument to Late runs before the explicit
// Early constructor in the second one. The two temporaries die in reverse
// order. Each argument expression runs just once.

import Core library "io";
import Cpp inline '''c++
inline int events = 0;
inline int steps = 0;
inline int Step() { return ++steps; }
inline void Record(int n) { events = 10 * events + n; }

struct Early {
  int code;
  explicit Early(int n) : code(n) { Record(1); }
  Early(const Early&) = delete;
  ~Early() { Record(4); }
};

struct Late {
  int code;
  Late(int n) : code(n) { Record(2); }
  Late(const Late&) = delete;
  ~Late() { Record(3); }
};

template<class T> void Pair(const Late& a, const Early& b) {
  if (b.code != a.code + 1) Record(9);
}
inline int Trace() {
  int result = events;
  events = 0;
  return result;
}
inline int Steps() { return steps; }
''';

fn Direct() {
  Cpp.Pair(i32, Cpp.Step(), Cpp.Early.Early(Cpp.Step()));
}

fn Run() -> i32 {
  Direct();
  Core.Print(Cpp.Trace());
  Core.Print(Cpp.Steps());
  return 0;
}
