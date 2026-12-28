// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// KNOWN-FAIL: OUTPUT-MISMATCH the first int argument is read after the second changes its source
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2003
//   38
//   8
//
// Both native parameters are plain ints passed by value.

import Core library "io";
import Cpp inline '''c++
int F(int before, int after) noexcept { return 10 * before + after; }
''';

class Ticket { var n: i32; }

fn Bump(ref t: Ticket) -> i32 {
  Core.Print(2000 + t.n);
  t.n += 5;
  return t.n;
}

fn Run() -> i32 {
  var t: Ticket = {.n = 3};
  Core.Print(Cpp.F(t.n, Bump(ref t)));
  Core.Print(t.n);
  return 0;
}
