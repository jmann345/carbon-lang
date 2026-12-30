// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ takes a Carbon class with a constructor for one without, so `{}` sets the fields to zero and doesn't call the constructor
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   3
//
// A class with a constructor is no aggregate in C++, and has no implicit default
// constructor. So `{}` calls the one from Carbon.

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
inline Carbon::Counter Return() { return {}; }
''';

fn Run() {
  Core.Print(Cpp.Direct());
  Core.Print(Cpp.Return().n);
}
