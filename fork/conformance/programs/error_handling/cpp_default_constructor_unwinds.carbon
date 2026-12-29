// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --cpp-exceptions=catch
// EXPECT-EXIT: 7
// EXPECT-STDOUT:
//   default unwound terminate
//
// The comma expression constructs L before D throws. The boundary must
// unwind L once before calling terminate. The target's body is never entered.

import Cpp inline '''c++
#include <cstdio>
#include <cstdlib>
#include <exception>

struct L {
  ~L() {
    std::fputs(std::uncaught_exceptions() == 1 ? "unwound " : "normal ", stdout);
  }
};
struct D {
  D() {
    std::fputs("default ", stdout);
    throw 17;
  }
};

struct S {
  int v;
  S(int a, const D& = (L{}, D{})) noexcept : v(a) {}
};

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
  var s: Cpp.S = Cpp.S.S(5);
  return s.v;
}
