// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// COMPILE-ARGS: --optimize=speed
// KNOWN-FAIL: OUTPUT-MISMATCH the resolver returns a labelled definition whose parameter still has dead_on_return, so the optimizer drops the write before the caller destroys the object
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1023
//   23
//
// The resolver returns the labelled definition. The caller still owns
// the parameter and must see the change that definition makes.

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
extern "C" auto Pick() noexcept -> decltype(&Impl) { return &Impl; }
extern "C" int Take(Carbon::Ticket) noexcept __attribute__((ifunc("Pick")));
''';

fn Call() -> i32 { return Cpp.Take(Make(3)); }

fn Run() {
  Core.Print(Call());
}
