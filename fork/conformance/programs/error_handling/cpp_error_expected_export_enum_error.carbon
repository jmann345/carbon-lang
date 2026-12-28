// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL a Carbon function that returns `Core.Result(i32, E)` for a C++ `enum class` E is not callable from C++ (`failed to map Carbon return type to C++ type`)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   104
//
// The error of an exported `Core.Result` is a C++ `enum class` (B = 4).

import Core library "io";
import Cpp inline '''c++
enum class Cause { A = 3, B = 4 };
''';

fn Find(n: i32) -> Core.Result(i32, Cpp.Cause) {
  if (n < 0) { return Core.Result(i32, Cpp.Cause).Failure(Cpp.Cause.B); }
  return Core.Result(i32, Cpp.Cause).Success(n);
}

inline Cpp '''
#include <carbon/expected.h>
inline int Call(int n) {
  Carbon::expected<int, Cause> r = Carbon::Find(n);
  return r ? r.value() : 100 + static_cast<int>(r.error());
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.Call(7));
  Core.Print(Cpp.Call(-1));
  return 0;
}
