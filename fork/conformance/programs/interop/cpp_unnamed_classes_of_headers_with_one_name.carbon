// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the functions of the `impl`s for two C++ classes without a name have one symbol if the classes are at the same position of two headers with one file name
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// This is the text of two headers, `a/types.h` and `b/types.h`. A class without a
// name is identified by its position, and the position has no directory, because two
// compilations can open one file with different paths.

import Core library "io";
import Cpp inline '''c++
#line 1 "a/types.h"
struct { int a; } first;
#line 1 "b/types.h"
struct { int b; } second;
using First = decltype(first);
using Second = decltype(second);
''';

interface Name { fn Get() -> i32; }

impl Cpp.First as Name { fn Get() -> i32 { return 1; } }
impl Cpp.Second as Name { fn Get() -> i32 { return 2; } }

fn Run() -> i32 {
  Core.Print(Cpp.First.(Name.Get)());
  Core.Print(Cpp.Second.(Name.Get)());
  return 0;
}
