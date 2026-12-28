// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH both template calls destroy the original ticket as well as a copy
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1014
//   14
//   1
//   1017
//   17
//   2
//
// Each instantiation of Call passes a fresh Ticket to the same concrete
// C++ function. Its destructor runs before Call returns the integer.

import Core library "io";
import Cpp;

var destroyed: i32 = 0;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(1000 + self.id);
      destroyed += 1;
    }
  }
}

fn Make(n: i32) -> Ticket {
  returned var t: Ticket = {.id = n};
  return var;
}

inline Cpp '''c++
int Take(Carbon::Ticket t) noexcept {
  t.id += 10;
  return t.id;
}
''';

fn Call[template T: type](unused tag: T, n: i32) -> i32 {
  return Cpp.Take(Make(n));
}

fn Run() -> i32 {
  Core.Print(Call(true, 4));
  Core.Print(destroyed);
  Core.Print(Call(0 as i32, 7));
  Core.Print(destroyed);
  return 0;
}
