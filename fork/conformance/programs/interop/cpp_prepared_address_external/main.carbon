// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1011
//   11
//   1
//
// C++ stores the address of Take before anything completes the class of its
// parameter, as for a table of callbacks.

import Core library "io";
import Tickets library "tickets";
import Cpp;

inline Cpp '''c++
int Take(Carbon::Tickets::Ticket) noexcept;
int (*handler)(Carbon::Tickets::Ticket) noexcept = Take;
''';

fn Call() -> i32 { return Cpp.Take(Tickets.Make(1)); }

fn Run() -> i32 {
  Core.Print(Call());
  Core.Print(Tickets.Count());
  return 0;
}
