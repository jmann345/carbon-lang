// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// KNOWN-FAIL: OUTPUT-MISMATCH C++ copies the class after Bump changes it
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   34
//
// A C++ parameter that is passed by value is a copy, which is made before the
// next argument is evaluated.

import Core library "io";

import Cpp inline '''c++
struct S { int n; };
inline S MakeS(int n) { return {n}; }
inline int Take(S a, int b) { return 10 * a.n + b; }
''';

class Cell { var s: Cpp.S; }
fn Bump(ref c: Cell) -> i32 {
  c.s.n = 9;
  return 4;
}

fn Run() {
  var cell: Cell = {.s = Cpp.MakeS(3)};
  Core.Print(Cpp.Take(cell.s, Bump(ref cell)));
}
