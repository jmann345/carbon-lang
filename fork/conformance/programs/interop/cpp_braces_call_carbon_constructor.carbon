// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ takes a Carbon class with a constructor for an aggregate, so `{1}` sets the first field and doesn't call the constructor
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   101
//   101
//
// `Carbon::Pair{1}` and `Carbon::Pair(1)` call the same constructor, as for a
// C++ class that has one.

import Core library "io";
import Cpp;

class Pair {
  var a: i32;
  var b: i32;
  fn Pair(a: i32) -> Self { return {.a = a, .b = 100}; }
}

inline Cpp '''c++
inline int Braces() {
  Carbon::Pair pair{1};
  return pair.a + pair.b;
}
inline int Parens() {
  Carbon::Pair pair(1);
  return pair.a + pair.b;
}
''';

fn Run() {
  Core.Print(Cpp.Braces());
  Core.Print(Cpp.Parens());
}
