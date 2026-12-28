// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --cpp-exceptions=catch
// EXPECT-EXIT: 7
// EXPECT-STDOUT:
//   1017
//   1008
//   terminate
//
// The retained view is never called. The caller must observe both
// mutations while unwinding from the direct Take definition.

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
#include <cstdio>
#include <cstdlib>
#include <exception>

inline void Arm() noexcept {
  std::set_terminate([]() noexcept {
    std::puts("terminate");
    std::fflush(stdout);
    std::_Exit(7);
  });
}

struct Plain {
  int id;
  Plain(const Plain& p) noexcept : id(p.id) {}
};
int Other(Plain, int, Plain) __asm__("Take");
[[gnu::used]] static auto* const keep = &Other;
extern "C" int Take(Carbon::Ticket a, int n, Carbon::Ticket b) {
  a.id += n;
  b.id += 2 * n;
  if (n > 0) throw 1;
  return a.id + b.id;
}
''';

fn Call(n: i32) -> i32 { return Cpp.Take(Make(3), n, Make(7)); }

fn Run() -> i32 {
  Cpp.Arm();
  Core.Print(Call(5));
  return 1;
}
