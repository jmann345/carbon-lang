// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   100
//   200
//   100
//   200
//   200
//
// The same uses call the same operators in the file of the operators and in
// another one. The first use doesn't decide what the second one calls.

import Core library "io";
import library "x";
import library "own";
import Cpp;

inline Cpp '''c++
inline void Before(const Carbon::X& x, const Carbon::Own& own) { x + own; }
''';

inline Cpp '''c++
#include <string_view>
inline void After(const Carbon::X& x, const Carbon::Own& own) { x + own; }
''';

fn Run() -> i32 {
  let x: X = {.v = 10};
  let own: Own = {.n = 1};
  AddInOwn(x, own);
  Cpp.Before(x, own);
  Cpp.After(x, own);
  let unused sum: str = x + own;
  return 0;
}
