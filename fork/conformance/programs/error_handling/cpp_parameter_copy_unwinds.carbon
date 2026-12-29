// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --cpp-exceptions=catch
// EXPECT-EXIT: 7
// EXPECT-STDOUT:
//   copied throwing unwound terminate
//
// Whichever parameter is initialized first, its copy completes before the
// next copy throws. Only that completed copy should be destroyed here.

import Cpp inline '''c++
#include <cstdio>
#include <cstdlib>
#include <exception>

static int copies;

struct Packet {
  int n = 0;
  Packet() noexcept {}
  Packet(const Packet&) : n(++copies) {
    if (n == 2) {
      std::fputs("throwing ", stdout);
      throw 3;
    }
    std::fputs("copied ", stdout);
  }
  ~Packet() {
    if (n == 1 && std::uncaught_exceptions() == 1) {
      std::fputs("unwound ", stdout);
    } else {
      std::fputs("unexpected ", stdout);
    }
  }
};

inline int Take(Packet, Packet) noexcept {
  std::fputs("body ", stdout);
  return 0;
}

inline void Arm() noexcept {
  std::set_terminate([]() noexcept {
    std::puts("terminate");
    std::fflush(stdout);
    std::_Exit(7);
  });
}
''';

fn Run() -> i32 {
  Cpp.Arm();
  var a: Cpp.Packet = Cpp.Packet.Packet();
  var b: Cpp.Packet = Cpp.Packet.Packet();
  return Cpp.Take(a, b);
}
