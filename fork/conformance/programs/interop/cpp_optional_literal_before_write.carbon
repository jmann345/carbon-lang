// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   34
//   4
//
// Both arms of the optional conversion must finish before Replace runs.
// A late conversion sees Some(9) twice and would print 94 twice.

import Core library "io";

import Cpp inline '''c++
#include <optional>
inline int Digit(const std::optional<int>& value) { return value.value_or(0); }
''';

class Ticket { var o: Core.Optional(i32); }

fn Replace(ref t: Ticket) -> i32 {
  t.o = Core.Optional(i32).Some(9);
  return 4;
}

fn Capture(ref t: Ticket) {
  var pair: (Cpp.std.optional(i32), i32) = (t.o, Replace(ref t));
  Core.Print(10 * Cpp.Digit(pair.0) + pair.1);
}

fn Run() -> i32 {
  var present: Ticket = {.o = Core.Optional(i32).Some(3)};
  var absent: Ticket = {.o = Core.Optional(i32).None()};
  Capture(ref present);
  Capture(ref absent);
  return 0;
}
