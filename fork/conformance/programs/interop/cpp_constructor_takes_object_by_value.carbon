// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ copies the bytes of an object instead of calling a constructor with a value parameter of the class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//
// `Carbon::Counter(counter)` calls the constructor of the class that takes a
// `Counter`.

import Core library "io";
import Cpp;

class Counter {
  var n: i32;
  fn Counter(other: Self) -> Self { return {.n = other.n + 10}; }
}

inline Cpp '''c++
inline int Copy(Carbon::Counter& counter) {
  Carbon::Counter copy(counter);
  return copy.n;
}
''';

fn Run() {
  var counter: Counter = {.n = 1};
  Core.Print(Cpp.Copy(ref counter));
}
