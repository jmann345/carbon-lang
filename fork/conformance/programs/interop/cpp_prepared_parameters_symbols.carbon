// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   817
//   817
//   817
//   6
//   75
//
// Two caller-owned slots surround an ordinary int. Exercise an early alias,
// a late ifunc and a symbol declared with a different LLVM result type.

import Core library "io";
import Cpp;

var drops: i32 = 0;
var total: i32 = 0;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      drops += 1;
      total += self.id;
    }
  }
}

fn Make(n: i32) -> Ticket {
  returned var t: Ticket = {.id = n};
  return var;
}

inline Cpp '''c++
static int Update(Carbon::Ticket& a, int n, Carbon::Ticket& b) noexcept {
  a.id += n;
  b.id += 2 * n;
  return 100 * a.id + b.id;
}

#if defined(__linux__) && defined(__x86_64__) && defined(__LP64__)
extern "C" int Impl(Carbon::Ticket a, int n, Carbon::Ticket b) noexcept {
  return Update(a, n, b);
}
extern "C" int Early(Carbon::Ticket, int, Carbon::Ticket) noexcept
    __attribute__((alias("Impl")));
extern "C" auto Resolve() noexcept -> decltype(&Impl) { return &Impl; }
extern "C" int Late(Carbon::Ticket, int, Carbon::Ticket) noexcept;

long Other(Carbon::Ticket*, int, Carbon::Ticket*) noexcept __asm__("Label");
long Other(Carbon::Ticket* a, int n, Carbon::Ticket* b) noexcept {
  return Update(*a, n, *b);
}
extern "C" int Label(Carbon::Ticket, int, Carbon::Ticket) noexcept;
#else
int Early(Carbon::Ticket a, int n, Carbon::Ticket b) noexcept {
  return Update(a, n, b);
}
int Late(Carbon::Ticket a, int n, Carbon::Ticket b) noexcept {
  return Update(a, n, b);
}
int Label(Carbon::Ticket a, int n, Carbon::Ticket b) noexcept {
  return Update(a, n, b);
}
#endif
''';

fn Exercise(n: i32) {
  Core.Print(Cpp.Early(Make(3), n, Make(7)));
  Core.Print(Cpp.Late(Make(3), n, Make(7)));
  Core.Print(Cpp.Label(Make(3), n, Make(7)));
}

inline Cpp '''c++
#if defined(__linux__) && defined(__x86_64__) && defined(__LP64__)
extern "C" int Late(Carbon::Ticket, int, Carbon::Ticket) noexcept
    __attribute__((ifunc("Resolve")));
#endif
''';

fn Run() -> i32 {
  Exercise(5);
  Core.Print(drops);
  Core.Print(total);
  return 0;
}
