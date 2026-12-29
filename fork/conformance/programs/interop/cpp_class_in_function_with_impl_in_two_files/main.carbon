// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// The library has an `impl` for a C++ class that both files declare, and this file
// has one for a class of the same name in a function. The two functions need two
// symbols.

import Core library "io";
import Cpp inline '''c++
struct Point { int y; };
inline auto MakeLocal() {
  typedef struct { int x; } Point;
  return Point{1};
}
using Local = decltype(MakeLocal());
''';
import library "name";

impl Cpp.Local as Name { fn Get() -> i32 { return 2; } }

fn Run() -> i32 {
  Core.Print(GetOfPoint());
  Core.Print(Cpp.Local.(Name.Get)());
  return 0;
}
