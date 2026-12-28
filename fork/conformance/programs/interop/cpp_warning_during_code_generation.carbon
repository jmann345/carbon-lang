// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes if Clang gives a warning while it generates code (`CHECK failure ... Missing flush before destruction`)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//
// Clang warns that the alias has another type than the function, which it only
// finds when it generates code. That is a warning, so the program compiles.

import Core library "io";
import Cpp inline '''c++
extern "C" long Implementation(long n) noexcept { return n + 1; }
extern "C" int Narrow(int n) noexcept __attribute__((alias("Implementation")));
''';

fn Run() { Core.Print(Cpp.Narrow(1)); }
