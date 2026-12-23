// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL a class that is generic or in a generic cannot have a `static var`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   9
//   5
//   1
//
// C++ names the static member variables of two specifics of a generic Carbon
// class. They are the variables that Carbon uses.

import Core library "io";
import Cpp;

class Counter(T: type) { static var n: i32 = 5; }

inline Cpp '''c++
inline int Get() { return Carbon::Counter<int>::n; }
inline int GetLong() { return Carbon::Counter<long>::n; }
inline void Set(int n) { Carbon::Counter<int>::n = n; }
''';

fn Run() -> i32 {
  Counter(i64).n = 9;
  Core.Print(Cpp.Get());
  Core.Print(Cpp.GetLong());
  Core.Print(Counter(i32).n);
  Cpp.Set(1);
  Core.Print(Counter(i32).n);
  return 0;
}
