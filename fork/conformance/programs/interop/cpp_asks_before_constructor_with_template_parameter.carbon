// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ doesn't know a constructor whose first parameter is a `ref` to a type that depends on a template parameter until C++ looks for a constructor
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   100
//   100
//
// `Carbon::Box<int>{i}` calls the constructor wherever it stands (fork decision
// F-083). It could be a copy constructor, and nothing tells before the argument
// for `T` is known.

import Core library "io";
import Cpp;

class Box(template T: Core.Copy) {
  var a: i32;
  var b: i32;
  fn Box(unused ref x: T) -> Self { return {.a = 5, .b = 100}; }
}

inline Cpp '''c++
inline int Before() {
  int i = 1;
  return Carbon::Box<int>{i}.b;
}
inline int Use() {
  int i = 1;
  return Carbon::Box<int>(i).b;
}
inline int After() {
  int i = 1;
  return Carbon::Box<int>{i}.b;
}
''';

fn Run() {
  Core.Print(Cpp.Before());
  Core.Print(Cpp.After());
}
