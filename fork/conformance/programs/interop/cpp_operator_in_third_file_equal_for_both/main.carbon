// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: OUTPUT-MISMATCH in a file that has neither class, C++20 prefers the `==` of `Own` with the operands exchanged to the one of `X`, because only the first is a member
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   1
//   2
//
// `x == own` calls the `impl` for `X` in each file, and `own == x` the one for
// `Own`.

import Core library "io";
import library "x";
import library "own";
import Cpp;

inline Cpp '''c++
inline void InThird(const Carbon::X& x, const Carbon::Own& own) {
  (void)(x == own);
  (void)(own == x);
}
''';

fn Run() -> i32 {
  let x: X = {.v = 10};
  let own: Own = {.n = 1};
  UseInOwn(x, own);
  Cpp.InThird(x, own);
  return 0;
}
