// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH an argument destroyed through its fields is copied by the C++ thunk
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   22211
//
// Only the fields have destructors. Count both and record their updated
// ids in destruction order, second (22) before first (11).

import Core library "io";
import Cpp;

var drops: i32 = 0;
var seen: i32 = 0;

class Part {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      drops += 1;
      seen = 100 * seen + self.id;
    }
  }
}
class Ticket {
  var first: Part;
  var second: Part;
}

fn Make(n: i32) -> Ticket {
  returned var t: Ticket = {.first = {.id = n}, .second = {.id = n + 1}};
  return var;
}

inline Cpp '''c++
int Take(Carbon::Ticket t) noexcept {
  t.first.id += 10;
  t.second.id += 20;
  return t.first.id + t.second.id;
}
''';

fn Call() -> i32 { return Cpp.Take(Make(1)); }

fn Run() -> i32 {
  let result: i32 = Call();
  Core.Print(10000 * drops + seen);
  return result - 33;
}
