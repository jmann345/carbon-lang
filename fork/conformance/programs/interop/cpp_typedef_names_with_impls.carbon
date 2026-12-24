// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes in lowering when two C++ classes that only have a typedef name each have an `impl` of one interface
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// Carbon's mangled name of a function of the `impl` has an empty name for such a
// class, so it is the same for both.

import Core library "io";
import Cpp inline '''c++
typedef struct { int value; } First;
typedef struct { int value; } Second;
''';

interface Name { fn Get() -> i32; }

impl Cpp.First as Name { fn Get() -> i32 { return 1; } }
impl Cpp.Second as Name { fn Get() -> i32 { return 2; } }

fn Run() -> i32 {
  Core.Print(Cpp.First.(Name.Get)());
  Core.Print(Cpp.Second.(Name.Get)());
  return 0;
}
