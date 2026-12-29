// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// KNOWN-FAIL: OUTPUT-MISMATCH the optional is converted for C++ after Bump changes it
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   34
//
// The first argument is converted before the second one is evaluated. This
// conversion has branches, one for each alternative.

import Core library "io";

import Cpp inline '''c++
#include <optional>
inline int Take(std::optional<int> a, int b) { return 10 * a.value_or(0) + b; }
''';

class Ticket { var o: Core.Optional(i32); }
fn Bump(ref t: Ticket) -> i32 {
  t.o = Core.Optional(i32).Some(9);
  return 4;
}

fn Run() -> i32 {
  var t: Ticket = {.o = Core.Optional(i32).Some(3)};
  Core.Print(Cpp.Take(t.o, Bump(ref t)));
  return 0;
}
