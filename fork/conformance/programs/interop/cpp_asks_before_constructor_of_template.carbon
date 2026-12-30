// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ doesn't know a constructor whose result type depends on a template parameter until C++ looks for a constructor
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   100
//   100
//
// `Carbon::Pair<int>{1}` calls the constructor wherever it stands (fork decision
// F-083). The result is the class, but it isn't written as `Self`.

import Core library "io";
import Cpp;

class Pair(template T: type) {
  var a: i32;
  var b: i32;
  fn Pair(a: i32) -> package.Pair(T) { return {.a = a, .b = 100}; }
}

inline Cpp '''c++
inline int Before() { return Carbon::Pair<int>{1}.b; }
inline int Use() { return Carbon::Pair<int>(1).b; }
inline int After() { return Carbon::Pair<int>{1}.b; }
''';

fn Run() {
  Core.Print(Cpp.Before());
  Core.Print(Cpp.After());
}
