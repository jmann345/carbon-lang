// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// KNOWN-FAIL: OUTPUT-MISMATCH the first parameter copies the field after Bump changes it
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   308
//   8
//
// The first int is copied before Bump changes its source. The second
// operand is a copy of the updated object.

import Core library "io";
import Cpp inline '''c++
struct V {
  int n;
  explicit V(int value) : n(value) {}
};
inline int operator-(int a, const V& b) { return 100 * a + b.n; }
inline int Sub(int a, const V& b) { return 100 * a + b.n; }
''';

fn Bump(ref t: Cpp.V) -> Cpp.V {
  t.n += 5;
  return t;
}

fn Run() -> i32 {
  var t: Cpp.V = Cpp.V.V(3);
  Core.Print(Cpp.Sub(t.n, Bump(ref t)));
  Core.Print(t.n);
  return 0;
}
