// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --cpp-exceptions=catch
// KNOWN-FAIL: OUTPUT-MISMATCH when a companion constructor throws neither prepared parameter is destroyed
// EXPECT-EXIT: 7
// EXPECT-STDOUT:
//   2 1 0 2 2
//
// The middle argument throws while constructing its by-value parameter.
// Record both addresses and IDs in actual factory completion order.
// At termination print births, attempts, entries, drops, and matching drops
// during unwinding in reverse completion order.

import Cpp inline '''c++
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <exception>

static std::uintptr_t origins[2];
static int ids[2], made, attempts, entries, drops, correct;
static bool ready;

inline void Arm() noexcept {
  std::set_terminate([]() noexcept {
    std::printf("%d %d %d %d %d\\n", made, attempts, entries, drops, correct);
    std::fflush(stdout);
    std::_Exit(7);
  });
}
inline void Born(int* _Nonnull p) noexcept {
  if (made < 2) {
    origins[made] = reinterpret_cast<std::uintptr_t>(p);
    ids[made] = *p;
  }
  ++made;
}
inline void Drop(int* _Nonnull p) noexcept {
  if (ready && drops < 2 && std::uncaught_exceptions() == 1 &&
      reinterpret_cast<std::uintptr_t>(p) == origins[1 - drops] &&
      *p == ids[1 - drops]) {
    ++correct;
  }
  ++drops;
}

inline void Attempt() noexcept {
  ++attempts;
  ready = made == 2 && drops == 0 && origins[0] != origins[1] &&
          ids[0] != ids[1];
}

struct Companion {
  int n;
  Companion() noexcept : n(1) {}
  Companion(const Companion&) = default;
  template <class T>
  Companion(T&&) {
    Attempt();
    throw 1;
  }
};
static_assert(__is_trivially_copyable(Companion));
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
[[gnu::noinline]] int Take(Carbon::Ticket, Companion,
                           Carbon::Ticket) noexcept {
  ++entries;
  return 0;
}
''';

fn Run() -> i32 {
  Cpp.Arm();
  var source: Cpp.Companion = Cpp.Companion.Companion();
  return Cpp.Take(Make(11), source, Make(22));
}
