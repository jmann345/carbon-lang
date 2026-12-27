// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH the pointer bridge only handles int results and the regular thunk destroys a second object
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1011
//   11
//   1
//   1011
//   11
//   1
//
// Each call updates one fresh parameter and destroys it once. The void
// function records the id in C++ and the long function returns it.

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
int observed = 0;
void TakeVoid(Carbon::Ticket t) noexcept {
  t.id += 10;
  observed = t.id;
}
int Observed() noexcept { return observed; }
long TakeLong(Carbon::Ticket t) noexcept {
  t.id += 10;
  return t.id;
}
''';

fn CallLong() -> i32 { return Cpp.TakeLong(Make(1)) as i32; }
fn Run() -> i32 {
  Cpp.TakeVoid(Make(1));
  Core.Print(Cpp.Observed());
  Core.Print(destroyed);
  destroyed = 0;
  Core.Print(CallLong());
  Core.Print(destroyed);
  return 0;
}
