// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ doesn't know a constructor whose result is deduced after the class is completed
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   100
//   100
//
// `Carbon::Pair{1}` calls the constructor wherever it stands (fork decision
// F-083). Here `Count` completes the class for C++ before the result of the
// constructor is deduced.

import Core library "io";
import Cpp;

inline Cpp '''c++
template <typename T, int N = sizeof(T)> int Size(T*) { return N; }
''';

class Pair {
  var a: i32;
  var b: i32;
  fn Count(ref self) -> i32 { return Cpp.Size(&self); }
  fn Pair(a: i32) -> auto { return {.a = a, .b = 100} as Self; }
}

inline Cpp '''c++
inline int Before() { return Carbon::Pair{1}.b; }
inline int Use() { return Carbon::Pair(1).b; }
inline int After() { return Carbon::Pair{1}.b; }
''';

fn Run() {
  Core.Print(Cpp.Before());
  Core.Print(Cpp.After());
}
