// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1013
//   13
//   1
//
// Retain a reference to the same ELF symbol with a different arity,
// return type and varargs. Only the matching Take definition is called.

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
long View(int, ...) noexcept __asm__("Take");
[[gnu::used]] static auto* const keep_view = &View;
extern "C" int Take(Carbon::Ticket, int) noexcept;
''';

fn Call() -> i32 { return Cpp.Take(Make(3), 10); }

inline Cpp '''c++
extern "C" int Take(Carbon::Ticket t, int delta) noexcept {
  t.id += delta;
  return t.id;
}
''';

fn Run() -> i32 {
  Core.Print(Call());
  Core.Print(destroyed);
  return 0;
}
