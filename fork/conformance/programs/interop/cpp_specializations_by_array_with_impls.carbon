// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL two C++ classes have one name in Carbon, and the compiler crashes on the second function of that name, if a template argument is an array, a vector, an `_Atomic` type, a pointer to a member, a template, a `_BitInt`, a floating-point value or a variable
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   4
//
// Two specializations for array types each have an `impl`.

import Core library "io";
import Cpp inline '''c++
template <class T> struct Box { int value; };
using Three = Box<int[3]>;
using Four = Box<int[4]>;
''';

interface Name { fn Get() -> i32; }
impl Cpp.Three as Name { fn Get() -> i32 { return 3; } }
impl Cpp.Four as Name { fn Get() -> i32 { return 4; } }

fn Run() -> i32 {
  Core.Print(Cpp.Three.(Name.Get)());
  Core.Print(Cpp.Four.(Name.Get)());
  return 0;
}
