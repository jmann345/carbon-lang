// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes in lowering when two C++ classes without a name or an enclosing class each have an `impl` of one interface
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// The functions of the two `impl`s have one symbol. Clang has no name for such a class
// that is the same in each file, so Carbon can't use one either.

import Core library "io";
import Cpp inline '''c++
struct { int value; } x;
struct { int value; } y;
using X = decltype(x);
using Y = decltype(y);
''';

interface Name { fn Get() -> i32; }

impl Cpp.X as Name { fn Get() -> i32 { return 1; } }
impl Cpp.Y as Name { fn Get() -> i32 { return 2; } }

fn Run() -> i32 {
  Core.Print(Cpp.X.(Name.Get)());
  Core.Print(Cpp.Y.(Name.Get)());
  return 0;
}
