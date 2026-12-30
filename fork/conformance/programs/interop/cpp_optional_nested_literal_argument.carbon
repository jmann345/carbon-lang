// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   104
//   105
//   106
//   3456
//   104
//   105
//   106
//   456
//
// The optional converts in the inner tuple of the first argument.
// Waiting for the inner tuple, outer tuple or call would change the
// leading digit to 4, 5 or 6 respectively. Each Step runs once.

import Core library "io";

import Cpp inline '''c++
#include <optional>
inline int Digit(const std::optional<int>& value) { return value.value_or(0); }
''';

class Ticket {
  var o: Core.Optional(i32);
  var n: i32;
}

fn Step(ref t: Ticket) -> i32 {
  t.n += 1;
  Core.Print(100 + t.n);
  t.o = Core.Optional(i32).Some(t.n);
  return t.n;
}

fn Observe(x: ((Cpp.std.optional(i32), i32), i32), last: i32) {
  Core.Print(1000 * Cpp.Digit(x.0.0) + 100 * x.0.1 + 10 * x.1 + last);
}

fn Capture(ref t: Ticket) {
  Observe(((t.o, Step(ref t)), Step(ref t)), Step(ref t));
}

fn Run() -> i32 {
  var present: Ticket = {.o = Core.Optional(i32).Some(3), .n = 3};
  var absent: Ticket = {.o = Core.Optional(i32).None(), .n = 3};
  Capture(ref present);
  Capture(ref absent);
  return 0;
}
