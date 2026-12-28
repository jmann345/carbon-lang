// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// COMPILE-ARGS: --optimize=speed
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1023
//   23
//
// The label belongs to the definition reached through two aliases.
// The destructor must see the edit even when the optimizer can remove
// a write that is dead on return.

import Core library "io";
import Cpp;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(1000 + self.id); }
  }
}

fn Make(n: i32) -> Ticket {
  returned var t: Ticket = {.id = n};
  return var;
}

inline Cpp '''c++
#pragma clang diagnostic ignored "-Wattribute-alias"
struct Plain {
  int id;
  Plain(const Plain& p) noexcept : id(p.id) {}
};
int Other(Plain) noexcept __asm__("Impl");
[[gnu::used]] static auto* const keep = &Other;
extern "C" int Impl(Carbon::Ticket t) noexcept {
  t.id += 20;
  return t.id;
}
extern "C" int Mid(Carbon::Ticket) noexcept __attribute__((alias("Impl")));
extern "C" int Take(Carbon::Ticket) noexcept __attribute__((alias("Mid")));
''';

fn Call() -> i32 { return Cpp.Take(Make(3)); }

fn Run() {
  Core.Print(Call());
}
