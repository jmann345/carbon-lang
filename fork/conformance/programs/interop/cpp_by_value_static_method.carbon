// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH a static member call destroys a second copy of the parameter
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1011
//   11
//   1
//
// Make initializes the static method's parameter. The one destructor
// observes the updated id before Call returns to Run.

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
struct Receiver {
  static int Take(Carbon::Ticket t) noexcept {
    t.id += 10;
    return t.id;
  }
};
''';

fn Call() -> i32 { return Cpp.Receiver.Take(Make(1)); }
fn Run() -> i32 {
  Core.Print(Call());
  Core.Print(destroyed);
  return 0;
}
