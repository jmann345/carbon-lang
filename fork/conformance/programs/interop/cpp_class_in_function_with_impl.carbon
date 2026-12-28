// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// A C++ class, and another one of the same name in a function. Each has its own
// `impl`.

import Core library "io";
import Cpp inline '''c++
struct Point { int y; };
inline auto MakeLocal() {
  typedef struct { int x; } Point;
  return Point{1};
}
using Local = decltype(MakeLocal());
''';

interface Name { fn Get() -> i32; }

impl Cpp.Point as Name { fn Get() -> i32 { return 1; } }
impl Cpp.Local as Name { fn Get() -> i32 { return 2; } }

fn Run() -> i32 {
  Core.Print(Cpp.Point.(Name.Get)());
  Core.Print(Cpp.Local.(Name.Get)());
  return 0;
}
