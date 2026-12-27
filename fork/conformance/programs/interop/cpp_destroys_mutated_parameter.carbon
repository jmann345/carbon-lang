// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   15
//   15
//   1
//
// C++ initializes the parameter directly from Make's result. Its destructor
// must see the same id that Take returns, and run once.

import Core library "io";
import Cpp;

var destroyed: i32 = 0;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(self.id);
      destroyed += 1;
    }
  }
}

fn Make(n: i32) -> Ticket { return {.id = n}; }

inline Cpp '''c++
__attribute__((noinline)) int Take(Carbon::Ticket t) {
  t.id += 10;
  return t.id;
}
int Call() { return Take(Carbon::Make(5)); }
''';

fn Run() -> i32 {
  Core.Print(Cpp.Call());
  Core.Print(destroyed);
  return 0;
}
