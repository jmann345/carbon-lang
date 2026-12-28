// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --cpp-exceptions=catch
// KNOWN-FAIL: OUTPUT-MISMATCH when the default throws the wrapper terminates without destroying the earlier temporary
// EXPECT-EXIT: 7
// EXPECT-STDOUT:
//   default unwound terminate
//
// The comma expression constructs L before D throws. The boundary must
// unwind L once before calling terminate. F's body is never entered.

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

inline int F(int a, const D& = (L{}, D{})) noexcept { return a; }
static_assert(!noexcept(F(42)));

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
  let a: i32 = 42;
  return Cpp.F(a);
}
