// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --cpp-exceptions=catch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   +1 temp copy void end -11 +2 temp copy long end -12 +3 +4 temp copy pair end -24 -13 done
//
// On success each native temporary ends before its ticket. One call per
// scope makes the expected cleanup independent of lifetime extension.

import Cpp inline '''c++
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <exception>

using Address = std::uintptr_t;
static Address home[5];
inline void Born(int* _Nonnull p) noexcept {
  home[*p] = reinterpret_cast<Address>(p);
  std::printf("+%d ", *p);
}
inline void Drop(int* _Nonnull p) noexcept {
  int slot = *p % 10;
  if (slot < 1 || slot > 4 || home[slot] != reinterpret_cast<Address>(p) ||
      std::uncaught_exceptions() != 0) std::_Exit(2);
  std::printf("-%d ", *p);
}

struct Reply {
  long first;
  long second;
  int code;
};
static volatile bool fail;
struct Watch {
  Watch() noexcept { std::printf("temp "); }
  ~Watch() noexcept(false) {
    std::printf("end ");
    if (fail) throw 17;
  }
};
struct Companion {
  int n;
  Companion() noexcept : n(5) {}
  Companion(const Companion&) = default;
  template <class T>
  Companion(T&& x, const Watch& = Watch{}) noexcept : n(x.n) {
    std::printf("copy ");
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
[[gnu::noinline]] void Small(Companion c, Carbon::Ticket t) noexcept {
  std::printf("void ");
  t.id += 2 * c.n;
}
[[gnu::noinline]] long Wide(Carbon::Ticket t, Companion c) noexcept {
  std::printf("long ");
  t.id += 2 * c.n;
  return -4294967296L - t.id;
}
[[gnu::noinline]] Reply Pair(Carbon::Ticket a, Companion c,
                            Carbon::Ticket b) noexcept {
  std::printf("pair ");
  a.id += 2 * c.n;
  b.id += 4 * c.n;
  return {a.id, b.id, 100 * a.id + b.id};
}
inline void Done() noexcept { std::puts("done"); }
''';

fn CallSmall() {
  var source: Cpp.Companion = Cpp.Companion.Companion();
  Cpp.Small(source, Make(1));
}

fn CallWide() -> i64 {
  var source: Cpp.Companion = Cpp.Companion.Companion();
  return Cpp.Wide(Make(2), source);
}

fn PairScore() -> i32 {
  var source: Cpp.Companion = Cpp.Companion.Companion();
  var answer: Cpp.Reply = Cpp.Pair(Make(3), source, Make(4));
  return answer.code;
}

fn Run() -> i32 {
  CallSmall();
  if (CallWide() != -4294967308) { return 2; }
  if (PairScore() != 1324) { return 3; }
  Cpp.Done();
  return 0;
}
