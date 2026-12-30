// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   1
//   0
//   0
//
// C++20 uses the `==` for a `!=` that the `impl` takes from the interface, and
// with the operands exchanged.

import Core library "io";
import library "x";
import library "own";
import Cpp;

inline Cpp '''c++
inline bool NotEqual(const Carbon::X& x, const Carbon::Own& own) {
  return x != own;
}
inline bool Reversed(const Carbon::X& x, const Carbon::Own& own) {
  return own == x;
}
''';

fn Print(b: bool) {
  if (b) { Core.Print(1); } else { Core.Print(0); }
}

fn Run() -> i32 {
  let x: X = {.v = 10};
  let own: Own = {.n = 1};
  Print(x != own);
  Print(NotEqualInOwn(x, own));
  Print(Cpp.NotEqual(x, own));
  Print(ReversedInOwn(x, own));
  Print(Cpp.Reversed(x, own));
  return 0;
}
