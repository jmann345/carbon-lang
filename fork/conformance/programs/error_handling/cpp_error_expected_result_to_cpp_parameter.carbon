// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL a `Core.Result` does not convert to the `Carbon::expected` parameter of a C++ function
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   107
//   107
//   107
//
// Carbon passes a `Core.Result` to C++ functions that take a `Carbon::expected` by
// value, by reference and by pointer. An error gives 100 + error.

import Core library "io";
import Cpp inline '''c++
#include <carbon/expected.h>
using X = Carbon::expected<int, int>;
inline int ByValue(X x) { return x ? x.value() : 100 + x.error(); }
inline int ByRef(const X& x) { return ByValue(x); }
inline int ByPointer(const X* x) { return ByValue(*x); }
''';

fn Run() -> i32 {
  Core.Print(Cpp.ByValue(Core.Result(i32, i32).Success(6)));
  var r: Core.Result(i32, i32) = Core.Result(i32, i32).Failure(7);
  Core.Print(Cpp.ByValue(r));
  Core.Print(Cpp.ByRef(r));
  Core.Print(Cpp.ByPointer(&r));
  return 0;
}
