// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1024
//   24
//   1
//
// An address-only declaration appears between the Carbon call and
// the inline definition. The definition returns int and takes one Ticket.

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
extern "C" inline int Take(Carbon::Ticket) noexcept;
''';

fn Call() -> i32 { return Cpp.Take(Make(4)); }

inline Cpp '''c++
void View(double, double) noexcept __asm__("Take");
[[gnu::used]] static auto* const keep_view = &View;
extern "C" inline int Take(Carbon::Ticket t) noexcept {
  t.id += 20;
  return t.id;
}
''';

fn Run() -> i32 {
  Core.Print(Call());
  Core.Print(destroyed);
  return 0;
}
