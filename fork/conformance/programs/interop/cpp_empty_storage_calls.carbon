// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   1
//   1
//   2
//   2
//   3
//
// Read the count while each empty parameter is alive and immediately after
// its call. Carbon calls C++ first. Then C++ calls its own function and
// finally the Carbon function, each time with the result of Make.

import Core library "io";
import Cpp;

var drops: i32 = 0;

class Ticket {
  impl as Core.DestroyImpl {
    fn Op(unused ref self) { drops += 1; }
  }
}

fn Make() -> Ticket { return {}; }
fn Count() -> i32 { return drops; }
fn Read(unused ticket: Ticket) -> i32 { return drops; }

inline Cpp '''c++
[[gnu::noinline]] int Take(Carbon::Ticket) { return Carbon::Count(); }
inline int CallCpp() { return Take(Carbon::Make()); }
inline int CallCarbon() { return Carbon::Read(Carbon::Make()); }
''';

fn Run() {
  Core.Print(Cpp.Take(Make()));
  Core.Print(drops);
  Core.Print(Cpp.CallCpp());
  Core.Print(drops);
  Core.Print(Cpp.CallCarbon());
  Core.Print(drops);
}
