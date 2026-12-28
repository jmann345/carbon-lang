// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// KNOWN-FAIL: OUTPUT-MISMATCH the method gets the new value of the first argument
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2003
//   38
//   8
//
// The receiver is independent of the two native int parameters.

import Core library "io";
import Cpp inline '''c++
struct Encoder {
  int scale;
  explicit Encoder(int n) noexcept : scale(n) {}
  int F(int before, int after) const noexcept { return scale * before + after; }
};
''';

class Ticket { var n: i32; }

fn Bump(ref t: Ticket) -> i32 {
  Core.Print(2000 + t.n);
  t.n += 5;
  return t.n;
}

fn Run() -> i32 {
  var t: Ticket = {.n = 3};
  var encoder: Cpp.Encoder = Cpp.Encoder.Encoder(10);
  Core.Print(encoder.F(t.n, Bump(ref t)));
  Core.Print(t.n);
  return 0;
}
