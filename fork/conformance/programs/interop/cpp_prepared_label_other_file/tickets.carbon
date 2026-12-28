// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Tickets library "tickets";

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

fn Count() -> i32 { return destroyed; }

inline Cpp '''c++
struct Plain {
  int id;
  Plain(const Plain& p) noexcept : id(p.id) {}
};
int Other(Plain) noexcept __asm__("Take");
[[gnu::used]] static auto* const keep = &Other;
extern "C" int Take(Carbon::Ticket t) noexcept {
  t.id += 80;
  return t.id;
}
''';
