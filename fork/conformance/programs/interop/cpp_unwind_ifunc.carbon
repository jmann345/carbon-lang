// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --cpp-exceptions=catch
// EXPECT-EXIT: 0
//
// A late ifunc takes an int between two equal tickets. The
// terminating handler requires both drops during unwinding, in reverse
// order of the factory calls, before control could return to Carbon.

import Cpp inline '''c++
#include <cstdint>
#include <cstdlib>
#include <exception>

using Address = std::uintptr_t;
static Address origin[2];
static Address made[2];
static int factories;
static int entries;
static int drops;
static bool valid = true;

inline void Arm() noexcept {
  std::set_terminate([]() noexcept {
    std::_Exit(valid && factories == 2 && entries == 1 && drops == 2 ? 0 : 2);
  });
}

inline void Remember(int slot, int* _Nonnull p) noexcept {
  auto address = reinterpret_cast<Address>(p);
  if (factories < 2) made[factories] = address;
  ++factories;
  origin[slot] = address;
}

inline void Observe(int* _Nonnull p) noexcept {
  auto address = reinterpret_cast<Address>(p);
  valid &= drops < 2 && address == made[1 - drops] &&
           std::uncaught_exceptions() == 1 &&
           ((address == origin[0] && *p == 17) ||
            (address == origin[1] && *p == 27));
  ++drops;
}
''';

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Cpp.Observe(&self.id); }
  }
}

fn Make(slot: i32) -> Ticket {
  returned var ticket: Ticket = {.id = 7};
  Cpp.Remember(slot, &ticket.id);
  return var;
}

inline Cpp '''c++
#if defined(__linux__) && defined(__x86_64__) && defined(__LP64__)
extern "C" [[gnu::noinline]] int Impl(Carbon::Ticket a, int delta, Carbon::Ticket b) {
#else
extern "C" [[gnu::noinline]] int TakeTwo(Carbon::Ticket a, int delta, Carbon::Ticket b) {
#endif
  ++entries;
  valid &= factories == 2 && drops == 0 && origin[0] != origin[1] &&
           reinterpret_cast<Address>(&a.id) == origin[0] &&
           reinterpret_cast<Address>(&b.id) == origin[1];
  a.id += delta;
  b.id += 2 * delta;
  if (a.id == 17 && b.id == 27) throw 340;
  return 0;
}
#if defined(__linux__) && defined(__x86_64__) && defined(__LP64__)
extern "C" auto ResolveTake() noexcept -> decltype(&Impl) { return &Impl; }
extern "C" int TakeTwo(Carbon::Ticket, int, Carbon::Ticket);
#endif
''';

fn Exercise(delta: i32) -> i32 {
  return Cpp.TakeTwo(Make(0), delta, Make(1));
}

inline Cpp '''c++
#if defined(__linux__) && defined(__x86_64__) && defined(__LP64__)
extern "C" int TakeTwo(Carbon::Ticket, int, Carbon::Ticket)
    __attribute__((ifunc("ResolveTake")));
#endif
''';

fn Run() -> i32 {
  Cpp.Arm();
  let unused result: i32 = Exercise(10);
  return 1;
}
