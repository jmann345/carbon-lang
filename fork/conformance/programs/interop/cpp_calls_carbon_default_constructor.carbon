// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   3
//   3
//
// A class with a constructor is no aggregate in C++, and has no implicit default
// constructor (fork decision F-083). So `{}` calls the one from Carbon.

import Core library "io";
import Cpp;

class Counter {
  var n: i32;
  fn Counter() -> Self { return {.n = 3}; }
}

inline Cpp '''c++
inline int Direct() {
  Carbon::Counter counter{};
  return counter.n;
}
inline int NoBraces() {
  Carbon::Counter counter;
  return counter.n;
}
inline Carbon::Counter Return() { return Carbon::Counter{}; }
''';

fn Run() {
  Core.Print(Cpp.Direct());
  Core.Print(Cpp.NoBraces());
  Core.Print(Cpp.Return().n);
}
