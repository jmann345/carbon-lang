// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --cpp-exceptions=catch
// EXPECT-EXIT: 7
// EXPECT-STDOUT:
//   5 1 0
//
// The C++ final overrider must unwind to the fence, destroying its local
// guard. The caller outside the Carbon frame must never see the exception.

import Cpp inline '''c++
#include <cstdio>
#include <cstdlib>
#include <exception>

struct Root { virtual ~Root() {} };
''';

class Result { var id: i32; var pad: i64; }

base class Middle {
  extend base: Cpp.Root;
  virtual fn Make(unused self, n: i32) -> Result {
    return {.id = n, .pad = 0};
  }
}

fn Read(m: Middle*) -> i32 { return m->Make(5).id; }

inline Cpp '''c++
inline int seen = 0, inside = 0, outside = 0;
struct Guard {
  int& count;
  ~Guard() { if (std::uncaught_exceptions()) ++count; }
};
struct Leaf : Carbon::Middle {
  Carbon::Result Make(int n) const override {
    seen = n;
    Guard inner{inside};
    throw n;
  }
};
inline int Driver() noexcept {
  std::set_terminate([]() noexcept {
    std::printf("%d %d %d\\n", seen, inside, outside);
    std::fflush(stdout);
    std::_Exit(7);
  });
  Leaf x;
  try {
    Guard outer{outside};
    return Carbon::Read(&x);
  } catch (...) {
    return 91;
  }
}
''';

fn Run() -> i32 { return Cpp.Driver(); }
