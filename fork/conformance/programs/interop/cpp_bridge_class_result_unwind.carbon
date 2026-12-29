// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --cpp-exceptions=catch
// EXPECT-EXIT: 0
//
// The same call first completes its result, then throws while constructing
// it. Both original inputs must die with their updates. Only the completed
// result has a destructor to run.

import Cpp inline '''c++
#include <cstdlib>
#include <exception>

static int* origin;
static int inputs, attempts, replies;
static bool valid = true;

struct Reply {
  int id;
  explicit Reply(int n) : id(n) {
    ++attempts;
    if (n == 17) throw 340;
  }
  ~Reply() noexcept {
    valid &= id == 11;
    ++replies;
  }
};

inline void Born(int* _Nonnull p) noexcept { origin = p; }
inline void Drop(int* _Nonnull p) noexcept {
  valid &= p == origin && *p == (inputs == 0 ? 11 : 17);
  valid &= std::uncaught_exceptions() == inputs;
  ++inputs;
}
inline void Arm() noexcept {
  valid &= inputs == 1 && attempts == 1 && replies == 1;
  std::set_terminate([]() noexcept {
    std::_Exit(valid && inputs == 2 && attempts == 2 && replies == 1 ? 0 : 2);
  });
}
''';

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Cpp.Drop(&self.id); }
  }
}

fn Make(n: i32) -> Ticket {
  returned var t: Ticket = {.id = n};
  Cpp.Born(&t.id);
  return var;
}

inline Cpp '''c++
[[gnu::noinline]] Reply Send(Carbon::Ticket t) {
  valid &= &t.id == origin;
  t.id += 10;
  return Reply(t.id);
}
''';

fn Call(n: i32) -> i32 {
  var reply: Cpp.Reply = Cpp.Send(Make(n));
  return reply.id;
}

fn Run() -> i32 {
  if (Call(1) != 11) { return 3; }
  Cpp.Arm();
  let unused result: i32 = Call(7);
  return 1;
}
