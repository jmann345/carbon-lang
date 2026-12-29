// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   43
//   42
//   1
//   -1
//
// The fresh parameter is on the left in Via and the right in Here.
// Both branches return before constructing it. No copy should run.

import Core library "io";
import library "tickets";
import Cpp;

inline Cpp '''c++
#ifndef PAIR_H_
#define PAIR_H_
extern "C" inline int Pair(Carbon::Ticket a, Carbon::Ticket b) noexcept {
  a.id += 10;
  b.id += 20;
  return a.id + b.id;
}
#endif
inline int Zero() noexcept {
  static volatile int zero = 0;
  return zero;
}
''';

fn Here(t: Ticket, n: i32) -> i32 {
  if (n == 0) { return 43; }
  return Cpp.Pair(t, Make(n));
}

fn Run() {
  var source: Ticket = Make(1);
  Core.Print(Here(source, Cpp.Zero()));
  Core.Print(Via(true, source, Cpp.Zero()));
  Core.Print(source.id);
}
