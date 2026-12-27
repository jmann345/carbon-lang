// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH a second argument makes the thunk copy the Carbon parameter and destroy both objects
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   122
//   22
//   1
//
// The extra scalar argument determines the write the destructor must see.

import Core library "io";
import Cpp;

var destroyed: i32 = 0;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(100 + self.id);
      destroyed += 1;
    }
  }
}

fn Make(n: i32) -> Ticket { return {.id = n}; }

inline Cpp '''c++
int Take2(Carbon::Ticket t, int delta) noexcept {
  t.id += delta;
  return t.id;
}
''';

fn Call() -> i32 {
  return Cpp.Take2(Make(2), 20);
}

fn Run() -> i32 {
  Core.Print(Call());
  Core.Print(destroyed);
  return 0;
}
