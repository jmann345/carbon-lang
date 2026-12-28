// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// Two specializations of a C++ template each have an `impl` with a generic
// function. Each file that calls a specific of it emits it, and the linker keeps
// one of each name. So one name for both would call the first one twice.

import Core library "io";
import Cpp inline '''c++
template <class T> struct Box { int value; };
''';

interface Name { fn Get(generic T: type) -> i32; }

impl Cpp.Box(i32) as Name { fn Get(generic T: type) -> i32 { return 1; } }
impl Cpp.Box(f32) as Name { fn Get(generic T: type) -> i32 { return 2; } }

fn Run() -> i32 {
  Core.Print(Cpp.Box(i32).(Name.Get)(bool));
  Core.Print(Cpp.Box(f32).(Name.Get)(bool));
  return 0;
}
