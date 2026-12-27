// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH the C++ thunk copies both Carbon arguments and destroys four objects
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   46
//   104
//   106
//   2
//
// Each parameter has its own result slot. Report the destructor values
// in sorted order so this test does not prescribe a cleanup order.

import Core library "io";
import Cpp;

var destroyed: i32 = 0;
var first: i32 = 0;
var second: i32 = 0;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      if (destroyed == 0) {
        first = 100 + self.id;
      } else {
        second = 100 + self.id;
      }
      destroyed += 1;
    }
  }
}

fn Make(n: i32) -> Ticket { return {.id = n}; }

inline Cpp '''c++
int TakeTwo(Carbon::Ticket a, Carbon::Ticket b) noexcept {
  a.id += 1;
  b.id += 2;
  return 10 * a.id + b.id;
}
''';

fn Call() -> i32 {
  return Cpp.TakeTwo(Make(3), Make(4));
}

fn Run() -> i32 {
  Core.Print(Call());
  Core.Print(if first < second then first else second);
  Core.Print(if first < second then second else first);
  Core.Print(destroyed);
  return 0;
}
