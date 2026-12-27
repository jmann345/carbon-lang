// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   15
//   55
//   1
//
// Calling through a function pointer gives the parameter the same lifetime.
// Its destructor sees the updated id, and the sum includes all six fields.

import Core library "io";
import Cpp;

var destroyed: i32 = 0;

class Ticket {
  var id: i32;
  var p1: i32;
  var p2: i32;
  var p3: i32;
  var p4: i32;
  var p5: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(self.id);
      destroyed += 1;
    }
  }
}

fn Make(n: i32) -> Ticket {
  return {.id = n, .p1 = n + 1, .p2 = n + 2, .p3 = n + 3,
          .p4 = n + 4, .p5 = n + 5};
}

inline Cpp '''c++
static_assert(sizeof(Carbon::Ticket) == 24);
__attribute__((noinline)) int Take(Carbon::Ticket t) {
  t.id += 10;
  return t.id + t.p1 + t.p2 + t.p3 + t.p4 + t.p5;
}
using Ptr = int (*)(Carbon::Ticket);
Ptr volatile fnTake = &Take;
int Call() { return fnTake(Carbon::Make(5)); }
''';

fn Run() -> i32 {
  Core.Print(Cpp.Call());
  Core.Print(destroyed);
  return 0;
}
