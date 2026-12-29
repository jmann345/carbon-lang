// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --cpp-exceptions=catch
// KNOWN-FAIL: COMPILE-FAIL the wrapper tries to copy the noncopyable Ticket before the default argument is evaluated
// EXPECT-EXIT: 7
// EXPECT-STDOUT:
//   +9 +1 +2 default member ticket2 -2 ticket1 -1 terminate
//
// Only the member of the failed default is complete. Both fresh tickets
// unwind, each before its own Part. The borrowed 9 remains alive.

import Cpp inline '''c++
#include <cstdio>
#include <cstdlib>
#include <exception>

static const void* origin[10];
struct Part {
  int id, initial;
  explicit Part(int n) noexcept : id(n), initial(n) {
    origin[n] = this;
    std::printf("+%d ", n);
  }
  Part(const Part&) = delete;
  Part(Part&&) = delete;
  ~Part() noexcept {
    if (origin[initial] != this || std::uncaught_exceptions() != 1) {
      std::_Exit(2);
    }
    std::printf("-%d ", id);
  }
};
inline void Parent(int id) noexcept { std::printf("ticket%d ", id); }

struct Member {
  ~Member() noexcept {
    if (std::uncaught_exceptions() != 1) std::_Exit(3);
    std::printf("member ");
  }
};
struct Default {
  Member member;
  Default() {
    std::printf("default ");
    throw 17;
  }
  ~Default() noexcept { std::_Exit(4); }
};

inline void Arm() noexcept {
  std::set_terminate([]() noexcept {
    std::puts("terminate");
    std::fflush(stdout);
    std::_Exit(7);
  });
}
''';

class Ticket {
  var part: Cpp.Part;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Cpp.Parent(self.part.id); }
  }
}

fn Make(n: i32) -> Ticket { return {.part = Cpp.Part.Part(n)}; }

inline Cpp '''c++
[[gnu::noinline]] int Take(Carbon::Ticket, const Carbon::Ticket&,
                          Carbon::Ticket, const Default& = Default{}) noexcept {
  return 1;
}
''';

fn Run() -> i32 {
  var kept: Ticket = Make(9);
  Cpp.Arm();
  return Cpp.Take(Make(1), kept, Make(2));
}
