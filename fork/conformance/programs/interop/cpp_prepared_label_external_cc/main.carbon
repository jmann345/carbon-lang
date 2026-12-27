// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1089
//   89
//   1
//
// The two declarations have the same LLVM function type. Only the first,
// address-only declaration is Win64. The provider and the call are SysV.

import Core library "io";
import Tickets library "tickets";
import Cpp;

inline Cpp '''c++
int __attribute__((ms_abi)) View(void*) noexcept __asm__("Take");
[[gnu::used]] static auto* const keep_view = &View;
extern "C" int Take(Carbon::Tickets::Ticket) noexcept;
''';

fn Call() -> i32 { return Cpp.Take(Tickets.Make(9)); }

fn Run() -> i32 {
  Core.Print(Call());
  Core.Print(Tickets.Count());
  return 0;
}
