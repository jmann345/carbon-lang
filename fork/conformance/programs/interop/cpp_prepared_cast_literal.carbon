// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH a cast literal still initializes a separate C++ parameter
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   10011
//
// Casting a literal produces a fresh Ticket for Take. One destructor
// must observe the id after Take changes it to 11.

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

inline Cpp '''c++
int Take(Carbon::Ticket t) noexcept {
  t.id += 10;
  return t.id;
}
''';

fn Call() -> i32 { return Cpp.Take({.id = 1} as Ticket); }

fn Run() -> i32 {
  let result: i32 = Call();
  Core.Print(10000 * drops + seen);
  return result - 11;
}
