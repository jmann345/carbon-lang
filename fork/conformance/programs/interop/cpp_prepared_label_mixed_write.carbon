// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// COMPILE-ARGS: --optimize=speed
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   818
//   8
//   18
//   2
//
// Only Adjust is called. A retained declaration of the same symbol
// describes parameters 1 and 3 as trivially destructible.

import Core library "io";
import Cpp;

var ticket_id: i32 = 0;
var stamp_id: i32 = 0;
var drops: i32 = 0;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { ticket_id = self.id; drops += 1; }
  }
}

class Stamp {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { stamp_id = self.id; drops += 1; }
  }
}

fn MakeTicket(n: i32) -> Ticket {
  returned var t: Ticket = {.id = n};
  return var;
}

fn MakeStamp(n: i32) -> Stamp {
  returned var s: Stamp = {.id = n};
  return var;
}

inline Cpp '''c++
struct Plain {
  int id;
  Plain(const Plain& p) noexcept : id(p.id) {}
};
int Other(int, Plain, int, Plain) noexcept __asm__("Adjust");
[[gnu::used]] static auto* const keep = &Other;
extern "C" int Adjust(int x, Carbon::Ticket a, int y, Carbon::Stamp b) noexcept {
  a.id += x;
  b.id += y;
  return 100 * a.id + b.id;
}
''';

fn Call(x: i32, y: i32) -> i32 {
  return Cpp.Adjust(x, MakeTicket(3), y, MakeStamp(7));
}

fn Run() -> i32 {
  Core.Print(Call(5, 11));
  Core.Print(ticket_id);
  Core.Print(stamp_id);
  Core.Print(drops);
  return 0;
}
