// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// Both classes have the name of the template. The symbols of the functions of the
// `impl`s have to differ.

import Core library "io";
import Cpp inline '''c++
struct S {};
struct Q {};
template <class T> struct Box { int value; };
''';

interface Name { fn Get() -> i32; }

impl Cpp.Box(Cpp.S) as Name { fn Get() -> i32 { return 1; } }
impl Cpp.Box(Cpp.Q) as Name { fn Get() -> i32 { return 2; } }

fn Run() -> i32 {
  Core.Print(Cpp.Box(Cpp.S).(Name.Get)());
  Core.Print(Cpp.Box(Cpp.Q).(Name.Get)());
  return 0;
}
