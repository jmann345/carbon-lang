// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   349
//   49
//   349
//   49
//
// Converting either optional can branch. The first conversion reads
// the old value before Replace and the last one reads the new value.
// Both conversions belong to the selected return.

import Core library "io";
import Cpp inline '''c++
#include <optional>
inline int Digit(const std::optional<int>& v) { return v.value_or(0); }
''';

class Ticket { var o: Core.Optional(i32); }

fn Replace(ref t: Ticket) -> i32 {
  t.o = Core.Optional(i32).Some(9);
  return 4;
}

fn Capture(ref t: Ticket, early: bool) -> auto {
  if (early) {
    return (t.o, Replace(ref t), t.o);
  }
  returned var p: (Cpp.std.optional(i32), i32, Cpp.std.optional(i32)) =
      (t.o, Replace(ref t), t.o);
  return var;
}

fn Show(p: (Cpp.std.optional(i32), i32, Cpp.std.optional(i32))) {
  Core.Print(100 * Cpp.Digit(p.0) + 10 * p.1 + Cpp.Digit(p.2));
}

fn Both(early: bool) {
  var present: Ticket = {.o = Core.Optional(i32).Some(3)};
  var absent: Ticket = {.o = Core.Optional(i32).None()};
  Show(Capture(ref present, early));
  Show(Capture(ref absent, early));
}

fn Run() -> i32 {
  Both(true);
  Both(false);
  return 0;
}
