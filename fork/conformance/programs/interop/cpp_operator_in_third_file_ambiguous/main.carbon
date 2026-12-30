// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: COMPILE-FAIL the `+=` for `Own*` is ambiguous with the one for `bool`, because its first parameter is `volatile`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11

import library "x";
import library "own";
import Core library "io";
import Cpp;

inline Cpp '''c++
inline int AddAssign(Carbon::X x, Carbon::Own own) {
  x += &own;
  return x.v;
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.AddAssign({.v = 10}, {.n = 1}));
  return 0;
}
