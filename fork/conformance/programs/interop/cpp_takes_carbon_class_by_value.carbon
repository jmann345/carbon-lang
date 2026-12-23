// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH a Carbon object that is passed to a C++ function by value is destroyed twice
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   1
//
// The parameter of the C++ function is the only object, so its destructor runs
// once.

import Core library "io";
import Cpp;

var destroyed: i32 = 0;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(unused ref self) { destroyed += 1; } }
}

fn Make() -> Ticket { return {.id = 5}; }

inline Cpp '''c++
int Take(Carbon::Ticket ticket) { return ticket.id; }
''';

fn Run() -> i32 {
  Core.Print(Cpp.Take(Make()));
  Core.Print(destroyed);
  return 0;
}
