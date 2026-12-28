// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL a plain C++ struct is rejected as the value of a `Core.Result`, with the wrong reason that it is not trivially copyable and destructible
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   24
//   103
//
// A Carbon function returns `Core.Result(Pair, i32)` for a trivially copyable C++
// struct, and C++ gets a `Carbon::expected<Pair, int>`. (2, 4) gives 24.

import Core library "io";
import Cpp inline '''c++
struct Pair { int a; long b; };
static_assert(__is_trivially_copyable(Pair) && __is_trivially_destructible(Pair));
inline Pair MakePair(int a, int b) { return Pair{a, b}; }
''';

fn Make(n: i32) -> Core.Result(Cpp.Pair, i32) {
  if (n < 0) { return Core.Result(Cpp.Pair, i32).Failure(-n); }
  return Core.Result(Cpp.Pair, i32).Success(Cpp.MakePair(n, n * 2));
}

inline Cpp '''
#include <carbon/expected.h>
inline int Call(int n) {
  Carbon::expected<Pair, int> r = Carbon::Make(n);
  return r ? r.value().a * 10 + static_cast<int>(r.value().b)
           : 100 + r.error();
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.Call(2));
  Core.Print(Cpp.Call(-3));
  return 0;
}
