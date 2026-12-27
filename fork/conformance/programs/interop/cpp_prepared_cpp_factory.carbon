// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH the C++ factory result is copied again into the C++ parameter
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   10011
//
// A C++ factory returns a fresh Carbon object. Its result initializes
// Take's parameter directly. One destructor must see 11.

import Core library "io";
import Cpp;

var drops: i32 = 0;
var seen: i32 = 0;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      drops += 1;
      seen = 100 * seen + self.id;
    }
  }
}

fn Make(n: i32) -> Ticket {
  returned var t: Ticket = {.id = n};
  return var;
}

inline Cpp '''c++
Carbon::Ticket CMake(int n) noexcept { return Carbon::Make(n); }
int Take(Carbon::Ticket t) noexcept {
  t.id += 10;
  return t.id;
}
''';

fn Call() -> i32 { return Cpp.Take(Cpp.CMake(1)); }

fn Run() -> i32 {
  let result: i32 = Call();
  Core.Print(10000 * drops + seen);
  return result - 11;
}
