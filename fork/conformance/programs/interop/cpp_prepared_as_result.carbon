// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH a by-value C++ argument returned by a Carbon conversion is destroyed twice
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   106
//   1106
//
// The conversion returns a fresh object of the parameter type.

import Core library "io";
import Cpp;

class Part {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(1000 + self.id); }
  }
}
class Ticket { var part: Part; }

fn Make(n: i32) -> Ticket {
  returned var t: Ticket = {.part = {.id = n}};
  return var;
}

class Number { var id: i32; }
impl Number as Core.As(Ticket) {
  fn Convert(self) -> Ticket { return Make(self.id); }
}

inline Cpp '''c++
int Take(Carbon::Ticket t) noexcept {
  t.part.id += 100;
  return t.part.id;
}
''';

fn Run() {
  var num: Number = {.id = 6};
  Core.Print(Cpp.Take(num as Ticket));
}
