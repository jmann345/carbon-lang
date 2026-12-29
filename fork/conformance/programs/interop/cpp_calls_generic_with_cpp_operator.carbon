// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — exporting Carbon templates/checked generics as C++ templates
// KNOWN-FAIL: COMPILE-FAIL lowering stops if C++ calls a checked generic function whose constraint is met by an operator of a C++ class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   15

import Core library "io";
import Cpp inline '''c++
struct Num {
  int v;
  Num(int n) : v(n) {}
  int operator+(int n) const { return v + n; }
};
''';

fn Add[T: Core.AddWith(i32) where .Result = i32](p: T*, n: i32) -> i32 {
  return *p + n;
}

inline Cpp '''c++
inline int AddFive(Num* num) { return Carbon::Add(num, 5); }
''';

fn Run() {
  var num: Cpp.Num = Cpp.Num.Num(10);
  Core.Print(Cpp.AddFive(&num));
}
