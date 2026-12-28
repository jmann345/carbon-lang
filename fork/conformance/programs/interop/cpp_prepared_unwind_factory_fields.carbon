// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --cpp-exceptions=catch
// EXPECT-EXIT: 0
//
// The first parameter comes from a C++ factory, the second from a runtime
// class initializer. Unwinding must destroy each updated field at its own
// parameter address before the handler terminates.

import Cpp inline '''c++
#include <cstdint>
#include <cstdlib>
#include <exception>

using Address = std::uintptr_t;
static Address origin, first, second;
static int factories, entries, drops;
static bool valid = true;

inline void Arm() noexcept {
  std::set_terminate([]() noexcept {
    std::_Exit(valid && factories == 1 && entries == 1 && drops == 2 ? 0 : 2);
  });
}

inline void Born(int* _Nonnull p) noexcept {
  ++factories;
  origin = reinterpret_cast<Address>(p);
}

inline void Observe(int* _Nonnull p) noexcept {
  auto address = reinterpret_cast<Address>(p);
  valid &= std::uncaught_exceptions() == 1 &&
           ((drops == 0 && address == second && *p == 27) ||
            (drops == 1 && address == first && *p == 17));
  ++drops;
}
''';

class Part {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Cpp.Observe(&self.id); }
  }
}

class Ticket { var part: Part; }

fn Make(n: i32) -> Ticket {
  returned var t: Ticket = {.part = {.id = n}};
  Cpp.Born(&t.part.id);
  return var;
}

inline Cpp '''c++
Carbon::Ticket Factory(int n) noexcept { return Carbon::Make(n); }

[[gnu::noinline]] int Take(Carbon::Ticket a, Carbon::Ticket b) {
  ++entries;
  first = reinterpret_cast<Address>(&a.part.id);
  second = reinterpret_cast<Address>(&b.part.id);
  valid &= drops == 0 && first == origin && first != second;
  a.part.id += 10;
  b.part.id += 20;
  throw 1;
}
''';

fn Exercise(n: i32) -> i32 {
  return Cpp.Take(Cpp.Factory(n), {.part = {.id = n}} as Ticket);
}

fn Run() -> i32 {
  Cpp.Arm();
  let unused result: i32 = Exercise(7);
  return 1;
}
