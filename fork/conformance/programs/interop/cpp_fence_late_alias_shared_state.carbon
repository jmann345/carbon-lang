// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --cpp-exceptions=catch
// EXPECT-EXIT: 0
//
// The second factory sees the write made by the interleaved scalar.
// There are two owned objects but both refer to one live Carbon local.
// Its states distinguish callee entry, local cleanup and each parameter.

import Cpp inline '''c++
#include <cstdint>
#include <cstdlib>
#include <exception>

using Address = std::uintptr_t;
static Address left, right, shared;
static int made, entries, locals, drops;
static bool valid = true;

inline void Arm() noexcept {
  std::set_terminate([]() noexcept {
    std::_Exit(valid && made == 2 && entries == 1 && locals == 1 && drops == 2
                   ? 0 : 2);
  });
}

inline void Born(int* _Nonnull id, int* _Nonnull state) noexcept {
  if (made == 0) {
    valid &= *id == 1 && *state == 0;
    left = reinterpret_cast<Address>(id);
    shared = reinterpret_cast<Address>(state);
  } else {
    valid &= made == 1 && *id == 2 && *state == 1 &&
             shared == reinterpret_cast<Address>(state);
    right = reinterpret_cast<Address>(id);
  }
  ++made;
}

inline void Drop(int* _Nonnull id, int* _Nonnull state) noexcept {
  Address address = reinterpret_cast<Address>(id);
  valid &= std::uncaught_exceptions() == 1 && locals == 1 &&
           reinterpret_cast<Address>(state) == shared &&
           ((drops == 0 && *state == 3 && address == right && *id == 22) ||
            (drops == 1 && *state == 4 && address == left && *id == 11));
  *state = drops == 0 ? 4 : 5;
  ++drops;
}

struct Local {
  int* state;
  ~Local() noexcept {
    valid &= std::uncaught_exceptions() == 1 && drops == 0 && *state == 2;
    *state = 3;
    ++locals;
  }
};
''';

class Ticket {
  var id: i32;
  var state: i32*;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Cpp.Drop(&self.id, self.state); }
  }
}

fn Make(n: i32, state: i32*) -> Ticket {
  returned var t: Ticket = {.id = n, .state = state};
  Cpp.Born(&t.id, t.state);
  return var;
}

fn Delta(state: i32*) -> i32 {
  *state = 1;
  return 10;
}

inline Cpp '''c++
#if defined(__linux__) && defined(__x86_64__) && defined(__LP64__)
extern "C" int Take(Carbon::Ticket, int, Carbon::Ticket) noexcept(false);
extern "C" int Impl(Carbon::Ticket a, int n, Carbon::Ticket b) noexcept(false) {
#else
extern "C" int Take(Carbon::Ticket a, int n, Carbon::Ticket b) noexcept(false) {
#endif
  ++entries;
  valid &= made == 2 && drops == 0 && left != right &&
           left == reinterpret_cast<Address>(&a.id) &&
           right == reinterpret_cast<Address>(&b.id) &&
           a.state == b.state && shared == reinterpret_cast<Address>(a.state) &&
           *a.state == 1;
  Local local{a.state};
  *b.state = 2;
  a.id += n;
  b.id += 2 * n;
  throw 1;
}
''';

fn Exercise() -> i32 {
  var state: i32 = 0;
  return Cpp.Take(Make(1, &state), Delta(&state), Make(2, &state));
}

inline Cpp '''c++
#if defined(__linux__) && defined(__x86_64__) && defined(__LP64__)
extern "C" int Take(Carbon::Ticket, int, Carbon::Ticket) noexcept(false)
    __attribute__((alias("Impl")));
#endif
''';

fn Run() -> i32 {
  Cpp.Arm();
  let unused result: i32 = Exercise();
  return 1;
}
