// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: COMPILE-FAIL only the file of the `impl` has its `[]`, which C++ needs as a member of X
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   111

import library "x";
import library "own";
import Core library "io";
import Cpp;

inline Cpp '''c++
inline int Index(const Carbon::X& x, const Carbon::Own& own) { return x[own]; }
''';

fn Run() -> i32 {
  Core.Print(Cpp.Index({.v = 10}, {.n = 1}));
  return 0;
}
