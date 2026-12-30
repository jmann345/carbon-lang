// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ doesn't know a constructor of a generic class whose result is deduced until C++ looks for a constructor
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   100
//   100
//
// `Carbon::Pair<int>{1}` calls the constructor wherever it stands (fork decision
// F-083). For a generic class, the result is only deduced with the class
// complete.

import Core library "io";
import Cpp;

class Pair(T: Core.Copy) {
  var a: T;
  var b: i32;
  fn Pair(a: T) -> auto { return {.a = a, .b = 100} as Self; }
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
