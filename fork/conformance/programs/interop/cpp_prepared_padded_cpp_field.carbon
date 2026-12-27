// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH the C++ thunk copies an argument containing a padded C++ record
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   10011
//
// Ticket contains a C++ struct with tail padding. Take reads both fields
// to update the id. One destructor must see 11.

import Core library "io";
import Cpp inline '''c++
struct A { long long a; char c; };
inline A Padded() noexcept { return {8, 2}; }
''';

var drops: i32 = 0;
var seen: i32 = 0;

class Ticket {
  var payload: Cpp.A;
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      drops += 1;
      seen = 100 * seen + self.id;
    }
  }
}

fn Make(n: i32) -> Ticket {
  returned var t: Ticket = {.payload = Cpp.Padded(), .id = n};
  return var;
}

inline Cpp '''c++
int Take(Carbon::Ticket t) noexcept {
  t.id += static_cast<int>(t.payload.a) + t.payload.c;
  return t.id;
}
''';

fn Call() -> i32 { return Cpp.Take(Make(1)); }

fn Run() -> i32 {
  let result: i32 = Call();
  Core.Print(10000 * drops + seen);
  return result - 11;
}
