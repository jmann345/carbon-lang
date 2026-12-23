// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   10
//
// A Carbon adapter is not derived from the class that it adapts in C++, so a
// class-scope `let` of that class is no member of it, and C++ overload
// resolution takes the other function.

import Core library "io";
import Cpp;

class Limits {
  let Max: i32 = 5;
  var v: i32;
}

class Adapter {
  extend adapt Limits;
  fn Ten(self: Self) -> i32 { return 10; }
}

inline Cpp '''
template <class T> auto MaxOf(const T& t, int) -> decltype(t.Max) { return t.Max; }
template <class T> int MaxOf(const T& t, long) { return t.Ten(); }
int Use() { Carbon::Adapter a; return MaxOf(a, 0); }
''';

fn Run() -> i32 {
  Core.Print(Cpp.Use());
  return 0;
}
