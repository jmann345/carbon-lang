// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --cpp-exceptions=catch
// KNOWN-FAIL: OUTPUT-MISMATCH the default's throwing destructor skips cleanup of the earlier temporary
// EXPECT-EXIT: 7
// EXPECT-STDOUT:
//   body drop unwound terminate
//
// The default survives the call. Its destructor throws after the noexcept
// function returns. The earlier temporary must still be destroyed.

import Cpp inline '''c++
#include <cstdio>
#include <cstdlib>
#include <exception>

struct Log {
  ~Log() {
    std::fputs(std::uncaught_exceptions() == 1 ? "unwound " : "normal ", stdout);
  }
};
struct Last {
  ~Last() noexcept(false) {
    std::fputs("drop ", stdout);
    throw 4;
  }
};

inline int Finish(int a, const Last& = (Log{}, Last{})) noexcept {
  std::fputs("body ", stdout);
  return a;
}
static_assert(!noexcept(Finish(1)));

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
  return Cpp.Finish(1);
}
