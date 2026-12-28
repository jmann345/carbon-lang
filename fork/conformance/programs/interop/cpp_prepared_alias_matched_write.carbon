// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1017
//   1008
//   817
//
// Take and Impl have the same declared parameter types. Keep the alternate
// view of Take's address, leaving the implementation symbol unambiguous.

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
#if defined(__linux__) && defined(__x86_64__) && defined(__LP64__)
struct Plain {
  int id;
  Plain(const Plain& p) noexcept : id(p.id) {}
};
int Other(Plain, int, Plain) noexcept __asm__("Take");
[[gnu::used]] static auto* const keep = &Other;
extern "C" int Impl(Carbon::Ticket a, int n, Carbon::Ticket b) noexcept {
#else
extern "C" int Take(Carbon::Ticket a, int n, Carbon::Ticket b) noexcept {
#endif
  a.id += n;
  b.id += 2 * n;
  return 100 * a.id + b.id;
}
#if defined(__linux__) && defined(__x86_64__) && defined(__LP64__)
extern "C" int Take(Carbon::Ticket, int, Carbon::Ticket) noexcept
    __attribute__((alias("Impl")));
#endif
''';

fn Call(n: i32) -> i32 { return Cpp.Take(Make(3), n, Make(7)); }

fn Run() -> i32 {
  Core.Print(Call(5));
  return 0;
}
