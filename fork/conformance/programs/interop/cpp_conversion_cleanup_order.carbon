// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2143
//   1234
//   1234
//   6
//
// The implicit conversion of the first argument to Late runs before the explicit
// Early constructor in the second one. The two temporaries die in reverse order
// on all three paths. Each argument expression runs just once.
//
// TODO: Where the types depend on a parameter, the conversion still runs after
// the second argument.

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

fn Checked[T: type](unused tag: T) {
  Cpp.Pair(T, Cpp.Step(), Cpp.Early.Early(Cpp.Step()));
}

fn Templated[template T: type](unused tag: T) {
  Cpp.Pair(T, Cpp.Step(), Cpp.Early.Early(Cpp.Step()));
}

fn Run() -> i32 {
  Direct();
  Core.Print(Cpp.Trace());
  Checked(0 as i32);
  Core.Print(Cpp.Trace());
  Templated(0 as i16);
  Core.Print(Cpp.Trace());
  Core.Print(Cpp.Steps());
  return 0;
}
