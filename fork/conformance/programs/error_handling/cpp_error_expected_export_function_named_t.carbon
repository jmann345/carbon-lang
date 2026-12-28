// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL a Carbon function named `T` that returns a `Core.Result` is not callable from C++: the compiler asks for `#include <carbon/expected.h>`, which is there
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   103
//
// A Carbon function may have any name, also one that `carbon/expected.h` uses for a
// template parameter. With the name `T2` this program works.

import Core library "io";
import Cpp;

fn T(n: i32) -> Core.Result(i32, i32) {
  if (n < 0) { return Core.Result(i32, i32).Failure(-n); }
  return Core.Result(i32, i32).Success(n);
}

inline Cpp '''
#include <carbon/expected.h>
inline int Call(int n) {
  auto r = Carbon::T(n);
  return r ? r.value() : 100 + r.error();
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.Call(4));
  Core.Print(Cpp.Call(-3));
  return 0;
}
