// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// COMPILE-ARGS: --optimize=speed
// KNOWN-FAIL: OUTPUT-MISMATCH the defining file has no prepared call, so an earlier declaration leaves dead_on_return on the parameter and the optimizer drops the write
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1089
//   89
//   1
//
// The caller sees only the right declaration. In the defining file an
// earlier declaration uses the same label for a different type.

import Core library "io";
import Tickets library "tickets";
import Cpp;

inline Cpp '''c++
extern "C" int Take(Carbon::Tickets::Ticket) noexcept;
''';

fn Call() -> i32 { return Cpp.Take(Tickets.Make(9)); }

fn Run() -> i32 {
  Core.Print(Call());
  Core.Print(Tickets.Count());
  return 0;
}
