// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --clang-arg=-fno-exceptions --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   103
//
// With `-fno-exceptions`, and in C++20, which has no `std::expected`, a Carbon
// function that returns a `Core.Result` is still a function that returns a
// `Carbon::expected`.

import Core library "io";
import Cpp;

fn Int(n: i32) -> Core.Result(i32, i32) {
  if (n < 0) { return Core.Result(i32, i32).Failure(-n); }
  return Core.Result(i32, i32).Success(n);
}

inline Cpp '''
#include <carbon/expected.h>
#include <version>
#if defined(__cpp_exceptions) || defined(__cpp_lib_expected)
#error this program is about C++ without exceptions and std::expected
#endif
inline int CallWithInt(int n) {
  Carbon::expected<int, int> r = Carbon::Int(n);
  return r ? *r : 100 + r.error();
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.CallWithInt(5));
  Core.Print(Cpp.CallWithInt(-3));
  return 0;
}
