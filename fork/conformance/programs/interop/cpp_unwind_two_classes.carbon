// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --cpp-exceptions=catch
// EXPECT-EXIT: 7
// EXPECT-STDOUT:
//   2003
//   1002
//   4
//   2009
//   1008
//   terminate
//
// Objects of two classes, each with its own destructor. The first call returns,
// and the second throws. Both destroy each object once, in reverse order.

import Core library "io";
import Cpp;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(1000 + self.id); }
  }
}

class Big {
  var weight: i64;
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(2000 + self.id); }
  }
}

fn MakeTicket(n: i32) -> Ticket { return {.id = n}; }
fn MakeBig(n: i32) -> Big { return {.weight = 1, .id = n}; }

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
int Take(Carbon::Ticket a, int n, Carbon::Big b) {
  a.id += n;
  b.id += n;
  if (n > 5) throw 1;
  return a.id + b.id - 1;
}
''';

fn Call(n: i32) -> i32 { return Cpp.Take(MakeTicket(1), n, MakeBig(2)); }

fn Run() -> i32 {
  Cpp.Arm();
  Core.Print(Call(1));
  Core.Print(Call(7));
  return 0;
}
